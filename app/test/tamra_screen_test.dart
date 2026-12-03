// TAMRA 화면을 가짜 서버로 띄워 눌러 봅니다(AI 신탁 플래너 · 언어 · 아카이브 담기 · 리스트 · 주문 카드 · 오류 상태).
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:jeju_hanbakwi/api/api_client.dart';
import 'package:jeju_hanbakwi/app_scope.dart';
import 'package:jeju_hanbakwi/auth/ai_key_store.dart';
import 'package:jeju_hanbakwi/auth/auth_service.dart';
import 'package:jeju_hanbakwi/auth/favorites_store.dart';
import 'package:jeju_hanbakwi/screens/tamra/decoder_tab.dart';
import 'package:jeju_hanbakwi/screens/tamra/tamra_screen.dart';
import 'package:jeju_hanbakwi/tamra/tamra_content.dart';
import 'package:jeju_hanbakwi/tamra/tamra_storage.dart';

import 'support.dart';

Future<MemoryTamraStorage> pumpTamra(WidgetTester tester, ApiClient api, {Size size = const Size(400, 900), PhotoPicker? pickPhoto}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final storage = MemoryTamraStorage();
  final auth = AuthService.disabled();
  await tester.pumpWidget(AppScope(
    api: api,
    auth: auth,
    favorites: FavoritesStore(api: api, auth: auth),
    shell: ShellController(),
    aiKey: AiKeyStore(MemoryKeyVault()),
    child: MaterialApp(home: TamraScreen(storage: storage, pickPhoto: pickPhoto ?? (_) async => null)),
  ));
  await tester.pumpAndSettle();
  return storage;
}

Future<void> openTab(WidgetTester tester, String label) async {
  // 위쪽 탭 줄은 옆으로 넘기는 줄이라, 좁은 폭에서는 먼저 그 탭이 보이게 옮긴 뒤 누릅니다.
  final tab = find.widgetWithText(Tab, label);
  await tester.ensureVisible(tab);
  await tester.pumpAndSettle();
  await tester.tap(tab);
  await tester.pumpAndSettle();
}

/// 지금 보이는 칸의 세로 스크롤(탭 줄 · 필터 줄은 가로 스크롤이라 빼고 고름).
Finder pageScroll() => find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).last;

Future<void> scrollTo(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(target, 200, scrollable: pageScroll());
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('첫 칸: 제목과 브랜드 철학, 신탁 버튼을 누르면 신탁 칸으로', (tester) async {
    await pumpTamra(tester, FakeApi());
    expect(find.text('TAMRA JEJU'), findsOneWidget);
    expect(find.textContaining('신의 술을 마시고,'), findsOneWidget);
    await tester.tap(find.textContaining('나만의 수호신 & 전통주 찾기'));
    await tester.pumpAndSettle();
    expect(find.text('STEP 1. 어떤 풍미의 술에 마음이 끌리나요?'), findsOneWidget);
  });

  testWidgets('AI 신탁 플래너: 다 고르지 않으면 안내, 셋 + 조건을 보내면 신탁 글 · 시간표 · 시음 날 · 논알코올 · 음주운전 안내', (tester) async {
    final api = FakeApi();
    await pumpTamra(tester, api);
    await openTab(tester, 'AI 신탁 플래너');
    final ask = find.textContaining('AI 신탁으로 코스 받기');
    await scrollTo(tester, ask);
    await tester.tap(ask);
    await tester.pump();
    expect(find.text('세 가지를 모두 골라 주세요.'), findsOneWidget);
    expect(api.oracleCalls, isEmpty);

    for (final label in ['상큼한 감귤·과실향', '에메랄드빛 동부 바다와 바람', '깊이 있는 양조장 & 로컬 미식 중심 (Core)']) {
      await scrollTo(tester, find.text(label));
      await tester.tap(find.text(label));
      await tester.pump();
    }
    final field = find.byType(TextField);
    await scrollTo(tester, field);
    await tester.enterText(field, '부모님과');
    await tester.tap(find.text('+ 비 오는 날'));
    await tester.pump();
    expect(find.text('부모님과, 비 오는 날'), findsOneWidget); // 칩이 입력칸 끝에 붙음

    await scrollTo(tester, ask);
    await tester.tap(ask);
    await tester.pumpAndSettle();
    expect(api.oracleCalls.single, {'flavor': 'citrus', 'scene': 'east', 'pace': 'deep', 'note': '부모님과, 비 오는 날', 'lang': 'ko'});

    for (final text in [
      '“설문대할망이 당신을 한라의 품으로 이끕니다…”',
      '간단 신탁 · AI 없이 규칙으로 짠 코스예요',
      'DAY 1 · 시간표 (CORE × LIGHT)',
      '🍶 시음이 있는 날 — 차는 두고 버스 · 택시로 이동해요.',
      '🧃 운전자를 위한 논알코올 대안',
    ]) {
      await scrollTo(tester, find.text(text));
      expect(find.text(text), findsOneWidget, reason: text);
    }
    final warn = find.textContaining('음주운전은 절대 안 됩니다');
    await scrollTo(tester, warn);
    expect(warn, findsOneWidget);

    // 시간표 칸의 ☆ 담기 → 머리말 ★ 수가 늘어남
    final save = find.text('☆ 담기').first;
    await scrollTo(tester, save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('★ 담음'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);

    final again = find.text('다시 고르기');
    await scrollTo(tester, again);
    await tester.tap(again);
    await tester.pumpAndSettle();
    expect(find.textContaining('설문대할망이 당신을'), findsNothing);
  });

  testWidgets('AI 신탁 플래너: 서버가 꺼지면 오류와 다시 시도', (tester) async {
    final api = FakeApi()..failOracle = true;
    await pumpTamra(tester, api);
    await openTab(tester, 'AI 신탁 플래너');
    for (final label in ['구수하고 깔끔한 곡물·청주', '한라산 자락과 중산간', '신화 투어 + 요즘 핫플 카페 균형']) {
      await scrollTo(tester, find.textContaining(label));
      await tester.tap(find.textContaining(label));
      await tester.pump();
    }
    final ask = find.textContaining('AI 신탁으로 코스 받기');
    await scrollTo(tester, ask);
    await tester.tap(ask);
    await tester.pumpAndSettle();
    final retry = find.text('다시 시도');
    await scrollTo(tester, retry);
    expect(find.textContaining('서버에 연결할 수 없어요'), findsOneWidget);
    api.failOracle = false;
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(api.oracleCalls, hasLength(2));
    await scrollTo(tester, find.text('DAY 1 · 시간표 (CORE × LIGHT)'));
    expect(find.text('DAY 1 · 시간표 (CORE × LIGHT)'), findsOneWidget);
  });

  testWidgets('언어를 바꾸면 탭 이름이 그 언어로', (tester) async {
    await pumpTamra(tester, FakeApi());
    await tester.tap(find.text('한국어'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckedPopupMenuItem<TamraLang>, 'EN'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(Tab, 'AI Oracle Planner'), findsOneWidget);
    expect(find.text('Drink the Spirits of Gods,\nWalk the Legends'), findsOneWidget);
  });

  testWidgets('아카이브: 담으면 ★ 수가 늘고, 리스트에서 주문 카드 수량을 바꾼다', (tester) async {
    final storage = await pumpTamra(tester, FakeApi());
    await openTab(tester, '아카이브');
    expect(find.text('몸국'), findsOneWidget);
    expect(find.text('🍶 콜키지 가능 / 매장 판매'), findsOneWidget);

    await tester.tap(find.text('☆ 담기').first);
    await tester.pumpAndSettle();
    expect(find.text('★ 담음'), findsOneWidget);
    expect(storage.values['mylist'], contains('food-momguk'));

    await tester.tap(find.text('★'));
    await tester.pumpAndSettle();
    expect(find.text('★ 내 탐라 리스트 (1)'), findsOneWidget);
    await tester.tap(find.text('🗨️ 주문 카드'));
    await tester.pumpAndSettle();
    expect(find.text('몸국 1인분 주세요.'), findsOneWidget);
    await tester.tap(find.text('+'));
    await tester.pump();
    expect(find.text('몸국 2인분 주세요.'), findsOneWidget);
    expect(find.text('🐖 돼지고기'), findsOneWidget);
  });

  testWidgets('내 탐라 리스트: 담은 것만으로 코스 짜기 → 그 id 만 보내고 결과 아래 음주운전 안내', (tester) async {
    final api = FakeApi();
    await pumpTamra(tester, api);
    await openTab(tester, '아카이브');
    final omegi = find.text('☆ 담기').at(1); // 오메기술
    await scrollTo(tester, omegi);
    await tester.tap(omegi);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('★'), -200, scrollable: pageScroll());
    await tester.tap(find.text('★'));
    await tester.pumpAndSettle();

    final plan = find.text('✨ 내 탐라 리스트로 코스 짜기');
    await scrollTo(tester, plan);
    await tester.tap(plan);
    await tester.pumpAndSettle();
    expect(api.oracleCalls.single, {'item_ids': ['spirit-omegi'], 'note': '', 'lang': 'ko'});
    final sober = find.text('🧃 운전자를 위한 논알코올 대안');
    await scrollTo(tester, sober);
    expect(find.textContaining('보리 미숫가루'), findsOneWidget);
    final warn = find.textContaining('음주운전은 절대 안 됩니다');
    await scrollTo(tester, warn);
    expect(find.text('다시 고르기'), findsNothing); // 리스트에서는 "다시 고르기" 없음

    // 수호신 코스 보기 → 리스트를 닫고 투어 탭으로
    final go = find.text('수호신 코스 · 패스포트 보기 →');
    await scrollTo(tester, go);
    await tester.tap(go);
    await tester.pumpAndSettle();
    expect(find.text('✨ 내 탐라 리스트로 코스 짜기'), findsNothing); // 리스트 화면은 닫힘
    final tabs = tester.widget<TabBar>(find.byType(TabBar));
    expect(tabs.controller!.index, 2); // 투어 탭
  });

  testWidgets('아카이브: 날씨로 거르고, 서버가 꺼지면 오류와 다시 시도', (tester) async {
    final api = FakeApi();
    await pumpTamra(tester, api);
    await openTab(tester, '아카이브');
    await tester.ensureVisible(find.textContaining('바람 부는 날'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('바람 부는 날'));
    await tester.pumpAndSettle();
    expect(find.text('김녕 해안'), findsOneWidget);
    expect(find.text('몸국'), findsNothing);

    api.failTamra = true;
    await tester.tap(find.text('전체'));
    await tester.pumpAndSettle();
    expect(find.textContaining('서버에 연결할 수 없어요'), findsWidgets);
    api.failTamra = false;
    await tester.tap(find.text('다시 시도'));
    await tester.pumpAndSettle();
    expect(find.text('김녕 해안'), findsOneWidget);
  });

  testWidgets('투어: 추천 일정 바로 위에 음주운전 금지 안내, 언어를 바꾸면 그 언어로', (tester) async {
    await pumpTamra(tester, FakeApi());
    await openTab(tester, '신화×핫플 투어');
    final warn = find.textContaining('음주운전은 절대 안 됩니다');
    await scrollTo(tester, warn);
    final itin = find.text('RECOMMENDED DAY ITINERARY (CORE × LIGHT)');
    expect(tester.getTopLeft(warn).dy, lessThan(tester.getTopLeft(itin).dy));

    await tester.tap(find.text('한국어'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckedPopupMenuItem<TamraLang>, 'EN'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Never drink and drive.'), findsOneWidget);
  });

  testWidgets('패스포트: 세 곳을 다 찍으면 배지와 기록서', (tester) async {
    await pumpTamra(tester, FakeApi());
    await openTab(tester, '주신 패스포트');
    for (var i = 0; i < 3; i++) {
      final todo = find.text('눌러서 방문 인증 (시뮬레이션)').first;
      await scrollTo(tester, todo);
      await tester.tap(todo);
      await tester.pump();
    }
    expect(find.text('3 / 3 STAMPS'), findsOneWidget);
    final record = find.text('📜 나의 탐라 주신 기록서 만들기');
    await scrollTo(tester, record);
    await tester.tap(record);
    await tester.pumpAndSettle();
    expect(find.text('🏮 찍은 스탬프'), findsOneWidget);
  });

  testWidgets('휴대폰 폭(360px)에서도 넘침 없이 그려진다', (tester) async {
    await pumpTamra(tester, FakeApi(), size: const Size(360, 740));
    for (final tab in ['AI 신탁 플래너', '신화×핫플 투어', '메뉴 디코더', '아카이브', '주신 패스포트']) {
      await openTab(tester, tab);
    }
    expect(tester.takeException(), isNull);

    // 신탁 결과(시간표 · 논알코올 · 안내)도 좁은 폭에서 넘치지 않는지
    await openTab(tester, 'AI 신탁 플래너');
    for (final label in ['상큼한 감귤·과실향', '에메랄드빛 동부 바다와 바람', '깊이 있는 양조장 & 로컬 미식 중심 (Core)']) {
      await scrollTo(tester, find.text(label));
      await tester.tap(find.text(label));
      await tester.pump();
    }
    final ask = find.textContaining('AI 신탁으로 코스 받기');
    await scrollTo(tester, ask);
    await tester.tap(ask);
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('다시 고르기'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('메뉴 디코더: 📷 메뉴판 찍기 → 신탁을 해독하는 중… → 메뉴 이름 · 가격, 처리 중에는 사진에서 고르기 잠김', (tester) async {
    final api = FakeApi()..menuGate = Completer<void>();
    final sources = <ImageSource>[];
    await pumpTamra(tester, api, pickPhoto: (source) async {
      sources.add(source);
      return Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2]);
    });
    await openTab(tester, '메뉴 디코더');
    final shot = find.text('📷 메뉴판 찍기');
    await scrollTo(tester, shot);
    await tester.tap(shot);
    await tester.pump(); // 사진을 받고 서버에 보내는 중
    await tester.pump();
    expect(find.textContaining('신탁을 해독하는 중…'), findsOneWidget);
    expect(tester.widget<TextButton>(find.widgetWithText(TextButton, '사진에서 고르기')).onPressed, isNull);
    api.menuGate!.complete(); // 서버가 답함
    await tester.pumpAndSettle();
    expect(sources, [ImageSource.camera]);
    expect(api.menuCalls, ['image/jpeg']);
    expect(find.text('🧪 가상 결과 · AI 를 부르지 않은 샘플 메뉴예요'), findsOneWidget);
    expect(find.text('메뉴 2개를 읽었어요'), findsOneWidget);
    expect(find.text('10,000원'), findsOneWidget);
    expect(find.text('가격 없음'), findsOneWidget);
    expect(tester.widget<TextButton>(find.widgetWithText(TextButton, '사진에서 고르기')).onPressed, isNotNull);
  });

  testWidgets('메뉴 디코더: 못 읽으면 "메뉴판을 다시 찍어 주세요", 카메라가 없으면 사진에서 고르라는 안내', (tester) async {
    final api = FakeApi()..menuFailStatus = 422;
    var cameraWorks = true;
    await pumpTamra(tester, api, pickPhoto: (source) async {
      if (!cameraWorks) throw Exception('no camera');
      return Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 1]);
    });
    await openTab(tester, '메뉴 디코더');
    final gallery = find.text('사진에서 고르기');
    await scrollTo(tester, gallery);
    await tester.tap(gallery);
    await tester.pumpAndSettle();
    expect(api.menuCalls, ['image/png']);
    expect(find.text('메뉴판을 다시 찍어 주세요'), findsOneWidget);
    cameraWorks = false;
    await tester.tap(find.text('📷 메뉴판 찍기'));
    await tester.pumpAndSettle();
    expect(find.text('카메라를 쓸 수 없어요. 사진에서 골라 주세요.'), findsOneWidget);
    expect(api.menuCalls, hasLength(1)); // 카메라가 안 되면 서버에 보내지 않음
  });
}
