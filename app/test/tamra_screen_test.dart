// TAMRA 화면을 가짜 서버로 띄워 눌러 봅니다(신탁 · 언어 · 아카이브 담기 · 리스트 · 주문 카드 · 오류 상태).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/api/api_client.dart';
import 'package:jeju_hanbakwi/app_scope.dart';
import 'package:jeju_hanbakwi/auth/ai_key_store.dart';
import 'package:jeju_hanbakwi/auth/auth_service.dart';
import 'package:jeju_hanbakwi/auth/favorites_store.dart';
import 'package:jeju_hanbakwi/screens/tamra/tamra_screen.dart';
import 'package:jeju_hanbakwi/tamra/tamra_content.dart';
import 'package:jeju_hanbakwi/tamra/tamra_storage.dart';

import 'support.dart';

Future<MemoryTamraStorage> pumpTamra(WidgetTester tester, ApiClient api, {Size size = const Size(400, 900)}) async {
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
    child: MaterialApp(home: TamraScreen(storage: storage)),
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

  testWidgets('신탁: 다 고르지 않으면 안내, 셋을 고르면 수호신과 술', (tester) async {
    await pumpTamra(tester, FakeApi());
    await openTab(tester, '신탁 퀴즈');
    final reveal = find.textContaining('나의 수호신 & 전통주 신탁 받기');
    await scrollTo(tester, reveal);
    await tester.tap(reveal);
    await tester.pump();
    expect(find.text('세 가지를 모두 골라 주세요.'), findsOneWidget);

    for (final label in ['상큼한 감귤·과실향', '에메랄드빛 동부 바다와 바람', '깊이 있는 양조장 & 로컬 미식 중심 (Core)']) {
      await scrollTo(tester, find.text(label));
      await tester.tap(find.text(label));
      await tester.pump();
    }
    await scrollTo(tester, reveal);
    await tester.tap(reveal);
    await tester.pumpAndSettle();
    expect(find.textContaining('영등할망 · 바람과 바다'), findsOneWidget);
  });

  testWidgets('언어를 바꾸면 탭 이름이 그 언어로', (tester) async {
    await pumpTamra(tester, FakeApi());
    await tester.tap(find.text('한국어'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckedPopupMenuItem<TamraLang>, 'EN'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(Tab, 'Oracle Quiz'), findsOneWidget);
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
    for (final tab in ['신탁 퀴즈', '신화×핫플 투어', '메뉴 디코더', '아카이브', '주신 패스포트']) {
      await openTab(tester, tab);
    }
    expect(tester.takeException(), isNull);
  });
}
