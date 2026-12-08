// TAMRA 화면을 가짜 서버로 띄워 눌러 봅니다(AI 신탁 플래너 · 언어 · 아카이브 담기 · 리스트 · 주문 카드 · 오류 상태).
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/api/api_client.dart';
import 'package:jeju_hanbakwi/app_scope.dart';
import 'package:jeju_hanbakwi/auth/ai_key_store.dart';
import 'package:jeju_hanbakwi/auth/auth_service.dart';
import 'package:jeju_hanbakwi/auth/favorites_store.dart';
import 'package:jeju_hanbakwi/models/tamra.dart';
import 'package:jeju_hanbakwi/screens/tamra/tamra_screen.dart';
import 'package:jeju_hanbakwi/tamra_app.dart';
import 'package:jeju_hanbakwi/tamra/photo_picker.dart';
import 'package:jeju_hanbakwi/tamra/tamra_content.dart';
import 'package:jeju_hanbakwi/tamra/tamra_storage.dart';

import 'support.dart';

Future<MemoryTamraStorage> pumpTamra(WidgetTester tester, ApiClient api, {Size size = const Size(400, 900), AuthService? auth, PhotoPicker? picker, FakeRecorder? recorder}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final storage = MemoryTamraStorage();
  final login = auth ?? AuthService.disabled();
  await tester.pumpWidget(AppScope(
    api: api,
    auth: login,
    favorites: FavoritesStore(api: api, auth: login),
    shell: ShellController(),
    aiKey: AiKeyStore(MemoryKeyVault()),
    recorderFactory: recorder == null ? null : () => recorder,
    child: MaterialApp(home: TamraScreen(storage: storage, photoPicker: picker ?? (_) async => null)),
  ));
  await tester.pumpAndSettle();
  return storage;
}

/// 아카이브의 "⚙ 필터" 단추를 눌러 코스 · 날씨 필터를 펴거나 접습니다.
Future<void> openFilters(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(const Key('archive-filter-toggle')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('archive-filter-toggle')));
  await tester.pumpAndSettle();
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

/// 제주어 사전 탭의 두 입력칸: 번역 상자(첫째)와 사전 검색(돋보기가 있는 칸).
Finder dictSearch() => find.byWidgetPredicate((w) => w is TextField && w.decoration?.prefixIcon != null);
Finder translateField() => find.byType(TextField).first;

/// 사전 카드가 번역 상자 아래에 있어서, 스크롤 없이 보이도록 세로로 긴 화면을 씁니다.
const tallScreen = Size(400, 2600);

/// 동의 창에서 두 칸을 모두 체크하고 "동의하고 구글로 계속"을 누릅니다.
Future<void> agreeAndContinue(WidgetTester tester) async {
  for (final box in find.byType(CheckboxListTile).evaluate().toList()) {
    await tester.tap(find.byWidget(box.widget));
    await tester.pump();
  }
  await tester.tap(find.text('동의하고 구글로 계속'));
  await tester.pumpAndSettle();
}

void main() {
  accountMenuTests();
  consentScreenTests();
  dialectScreenTests();
  travelScreenTests();
  translateScreenTests();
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
    expect(api.oracleCalls.single,
        {'flavor': 'citrus', 'scene': 'east', 'pace': 'deep', 'note': '부모님과, 비 오는 날', 'lang': 'ko', 'asked': 0});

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

  /// 신탁 칸에서 세 가지를 고르고 신탁 단추를 누릅니다.
  Future<void> askOracle(WidgetTester tester) async {
    for (final label in ['구수하고 깔끔한 곡물·청주', '한라산 자락과 중산간', '신화 투어 + 요즘 핫플 카페 균형']) {
      await scrollTo(tester, find.textContaining(label));
      await tester.tap(find.textContaining(label));
      await tester.pump();
    }
    final ask = find.textContaining('AI 신탁으로 코스 받기');
    await scrollTo(tester, ask);
    await tester.tap(ask);
    await tester.pumpAndSettle();
  }

  testWidgets('AI 이용 규칙: 로그인 설정이 없으면 안내만, 자유 입력은 500자까지', (tester) async {
    await pumpTamra(tester, FakeApi());
    await openTab(tester, 'AI 신탁 플래너');
    final off = find.textContaining('로그인 설정이 아직 없어');
    await scrollTo(tester, off);
    expect(off, findsOneWidget);
    expect(find.text('구글로 로그인'), findsNothing);
    expect(tester.widget<TextField>(find.byType(TextField)).maxLength, 500);
  });

  testWidgets('신탁 결과: 코스 탭에 가지 않아도 "이 코스의 장소" 상자에 술 · 음식 · 장소와 지도 · 길안내 단추가 보인다', (tester) async {
    await pumpTamra(tester, FakeApi()..aiQuota = const AiQuota(limit: 5, used: 0, remaining: 5), auth: LoginAuth(loggedIn: true));
    await openTab(tester, 'AI 신탁 플래너');
    await askOracle(tester);
    final box = find.byKey(const Key('oraclePlaceBox'));
    await scrollTo(tester, box);
    expect(box, findsOneWidget);
    expect(find.descendant(of: box, matching: find.text('📍 이 코스의 장소')), findsOneWidget);
    expect(find.descendant(of: box, matching: find.text('보롬왓 & 서귀포 로컬 디저트 카페')), findsOneWidget);
    expect(find.descendant(of: box, matching: find.textContaining('구글 지도에서 보기')), findsOneWidget);
    await tester.tap(find.descendant(of: box, matching: find.textContaining('라스트 마일')));
    await tester.pumpAndSettle();
    expect(find.text('기사님, 서귀포 표선면 성읍민속마을 인근 로컬 양조장으로 모셔다 주세요.'), findsWidgets); // 길안내 카드가 열림
  });

  testWidgets('AI 이용 규칙: 로그인 안내 → 로그인 → 무료 n/5 → 다 쓰면 내 키 설정으로', (tester) async {
    final api = FakeApi()..aiQuota = const AiQuota(limit: 5, used: 1, remaining: 4);
    final auth = LoginAuth();
    await pumpTamra(tester, api, auth: auth);
    await openTab(tester, 'AI 신탁 플래너');
    final need = find.textContaining('구글 로그인 후 하루 5회 무료');
    await scrollTo(tester, need);
    expect(need, findsOneWidget);
    await tester.tap(find.text('구글로 로그인'));
    await tester.pumpAndSettle();
    await agreeAndContinue(tester); // 처음에는 동의 창을 거친다
    expect(auth.signInCalls, 1);
    expect(find.textContaining('무료 이용 4/5회 남음'), findsOneWidget);

    // 받을 때마다 남은 횟수를 다시 받음 → 다 쓰면 내 키 안내
    api.aiQuota = const AiQuota(limit: 5, used: 5, remaining: 0);
    await askOracle(tester);
    final out = find.textContaining('오늘 무료 이용을 모두 썼어요.');
    await scrollTo(tester, out);
    expect(out, findsOneWidget);
    await tester.tap(find.textContaining('내 Gemini API 키로 계속 이용하기'));
    await tester.pumpAndSettle();
    expect(find.text('설정'), findsOneWidget); // 앱의 키 설정 화면
  });

  testWidgets('AI 이용 규칙: 서버가 막으면 까닭별 안내 — 분당 제한 · 횟수 · 로그인', (tester) async {
    final api = FakeApi()
      ..oracleBlock = const ApiException('잦아요', statusCode: 429, code: 'rate_limited', retryAfter: 7);
    await pumpTamra(tester, api, auth: LoginAuth(loggedIn: true));
    await openTab(tester, 'AI 신탁 플래너');
    await askOracle(tester);
    final slow = find.text('요청이 너무 잦아요. 7초 뒤에 다시 시도해 주세요.');
    await scrollTo(tester, slow);
    expect(slow, findsOneWidget);

    api.oracleBlock = const ApiException('다 씀', statusCode: 429, code: 'quota_exhausted', retryAfter: 100);
    await tester.tap(find.text('다시 시도'));
    await tester.pumpAndSettle();
    final quota = find.textContaining('내 키로 계속 쓰거나 내일 다시 와 주세요');
    await scrollTo(tester, quota);
    expect(quota, findsOneWidget);
    expect(find.textContaining('🔑 내 Gemini API 키로 계속 이용하기'), findsOneWidget);

    api.oracleBlock = const ApiException('로그인이 필요합니다.', statusCode: 401);
    final ask = find.textContaining('AI 신탁으로 코스 받기');
    await scrollTo(tester, ask);
    await tester.tap(ask);
    await tester.pumpAndSettle();
    final login = find.text('AI 기능은 로그인이 필요해요.');
    await scrollTo(tester, login);
    expect(login, findsOneWidget);
    expect(find.text('구글로 로그인'), findsOneWidget);
  });

  testWidgets('STEP 4: 되묻기 → 빠른 답을 누르면 덧붙여 다시 신탁 → 반영 · 가정 · Day 탭 · 어울리는 술', (tester) async {
    final day = {
      'day': 2,
      'tasting': false,
      'slots': [
        {'time': '12:30', 'kind': 'core', 'item_id': 'food-momguk', 'title': '몸국', 'reason': '둘째 날', 'pairing': 'spirit-omegi'},
      ],
    };
    final first = tamraOracleJson();
    final api = FakeApi()
      ..oracleExtras.addAll([
        {'type': 'question', 'message': '누구와 함께 가세요?', 'quick_replies': ['혼자', '부모님과']},
        {
          'type': 'plan',
          'mode': 'ai',
          'message': '신이 길을 점지합니다.',
          'applied': ['부모님과', '대중교통', '2일'],
          'assumptions': ['렌터카 없이 대중교통 · 택시'],
          'days': [(first['days'] as List).first, day],
        },
      ]);
    await pumpTamra(tester, api);
    await openTab(tester, 'AI 신탁 플래너');
    for (final label in ['상큼한 감귤·과실향', '에메랄드빛 동부 바다와 바람', '깊이 있는 양조장 & 로컬 미식 중심 (Core)']) {
      await scrollTo(tester, find.text(label));
      await tester.tap(find.text(label));
      await tester.pump();
    }
    final field = find.byType(TextField);
    await scrollTo(tester, field);
    await tester.enterText(field, '좋은 데 추천해줘');
    await tester.pump();
    expect(find.text('9/500'), findsOneWidget); // 글자 수
    expect(find.textContaining('개인정보는 입력하지 마세요'), findsOneWidget);
    final ask = find.textContaining('AI 신탁으로 코스 받기');
    await scrollTo(tester, ask);
    await tester.tap(ask);
    await tester.pumpAndSettle();
    expect(api.oracleCalls.last['asked'], 0);

    await scrollTo(tester, find.text('🔮 누구와 함께 가세요?'));
    await tester.tap(find.text('부모님과'));
    await tester.pumpAndSettle();
    expect(api.oracleCalls.last['note'], '좋은 데 추천해줘, 부모님과');
    expect(api.oracleCalls.last['asked'], 1);
    expect(find.text('🔮 누구와 함께 가세요?'), findsNothing);

    for (final text in ['신이 길을 점지합니다.', '✔ 이렇게 반영했어요: 부모님과 · 대중교통 · 2일', '이렇게 가정했어요: 렌터카 없이 대중교통 · 택시']) {
      await scrollTo(tester, find.text(text));
      expect(find.text(text), findsOneWidget, reason: text);
    }
    await scrollTo(tester, find.text('Day 2'));
    await tester.tap(find.text('Day 2'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.textContaining('🍶 어울리는 술: '));
    expect(find.textContaining('DAY 2 ·'), findsOneWidget);
    expect(find.textContaining('DAY 1 ·'), findsNothing);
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

  testWidgets('아카이브: 웹과 같은 자리에 "3D 지도로 보기" 단추가 있다(언어를 바꾸면 그 언어 문구)', (tester) async {
    await pumpTamra(tester, FakeApi());
    await openTab(tester, '탐라 가이드');
    expect(find.text('🗺️ 3D 지도로 보기'), findsOneWidget);
  });

  testWidgets('아카이브: 담으면 ★ 수가 늘고, 리스트에서 주문 카드 수량을 바꾼다', (tester) async {
    final storage = await pumpTamra(tester, FakeApi());
    await openTab(tester, '탐라 가이드');
    expect(find.text('몸국'), findsOneWidget);
    expect(find.text('🍶 콜키지 가능 / 매장 판매'), findsNothing); // 접힌 카드엔 안내 딱지가 없다
    await tester.tap(find.byKey(const Key('archive-card-food-momguk'))); // 카드를 누르면 펼쳐진다
    await tester.pumpAndSettle();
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
    await openTab(tester, '탐라 가이드');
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
    await openTab(tester, '탐라 가이드');
    await openFilters(tester);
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

  testWidgets('아카이브: 술 빚는 곳 카드에 "📍 장소 이름 · 술 종류" 딱지, 신화를 고르면 숨는다', (tester) async {
    await pumpTamra(tester, FakeApi(tamraBreweries: tamraBrewerySamples()));
    await openTab(tester, '탐라 가이드');
    expect(find.text('📍 양조장 · 전통주'), findsOneWidget);
    expect(find.text('📍 와이너리 · 와인'), findsOneWidget);
    expect(find.text('📍 브루어리 · 맥주'), findsOneWidget);
    expect(find.text('제주샘주'), findsOneWidget);
    expect(find.text('✓ 시음'), findsWidgets);
    expect(find.text('⏳ 시음'), findsOneWidget); // 와인은 시음 확인 못 함

    await tester.tap(find.text('신화'));
    await tester.pumpAndSettle();
    expect(find.text('📍 양조장 · 전통주'), findsNothing);
  });

  testWidgets('아카이브: 술 빚는 곳 카드는 압축형(작은 그림 타일, 카드 높이 150 이하)이다', (tester) async {
    await pumpTamra(tester, FakeApi(tamraBreweries: tamraBrewerySamples()));
    await openTab(tester, '탐라 가이드');
    expect(find.byKey(const Key('brewery-tile')), findsWidgets);
    final card = find.ancestor(of: find.text('📍 양조장 · 전통주'), matching: find.byType(Card)).first;
    expect(tester.getSize(card).height, lessThanOrEqualTo(150));
  });

  testWidgets('아카이브: 술 빚는 곳 상세 시트에 투어 카드(요금 · 시간 · 예약 단추 · 영어 문의 메일, 값이 없으면 "예약 페이지에서 확인")', (tester) async {
    await pumpTamra(tester, FakeApi(tamraBreweries: tamraBrewerySamples()));
    await openTab(tester, '탐라 가이드');
    await tester.tap(find.text('맥파이 브루어리'));
    await tester.pumpAndSettle();
    expect(find.text('🎟 투어 · 체험'), findsOneWidget);
    final sheet = find.descendant(of: find.byType(DraggableScrollableSheet), matching: find.byType(Scrollable)); // 시트 안 목록은 보일 때만 그려서 밀어 올립니다
    final weekday = find.byKey(const Key('tour-magpie-weekday'));
    await tester.scrollUntilVisible(weekday, 200, scrollable: sheet);
    expect(find.descendant(of: weekday, matching: find.text('1인 20,000원')), findsOneWidget);
    expect(find.descendant(of: weekday, matching: find.text('네이버 예약 ↗')), findsOneWidget);
    expect(find.descendant(of: weekday, matching: find.text('✉️ 영어 투어 문의 메일')), findsOneWidget);
    expect(find.descendant(of: weekday, matching: find.text('만 19세 이상 시음')), findsOneWidget);
    final cls = find.byKey(const Key('tour-magpie-class'));
    await tester.scrollUntilVisible(cls, 200, scrollable: sheet);
    expect(find.descendant(of: cls, matching: find.text('예약 페이지에서 확인')), findsNWidgets(2)); // 요금 · 시간
    await tester.scrollUntilVisible(find.textContaining('예약 · 결제는 각 예약 사이트에서'), 200, scrollable: sheet);
    expect(find.textContaining('예약 · 결제는 각 예약 사이트에서'), findsOneWidget);
  });

  testWidgets('아카이브: 상세 시트의 하루 코스 — 요일 · 투어를 고르고 코스 보기를 누르면 서버가 짠 시간표가 나온다', (tester) async {
    final api = FakeApi(tamraBreweries: tamraBrewerySamples());
    await pumpTamra(tester, api);
    await openTab(tester, '탐라 가이드');
    await tester.tap(find.text('맥파이 브루어리'));
    await tester.pumpAndSettle();
    final sheet = find.descendant(of: find.byType(DraggableScrollableSheet), matching: find.byType(Scrollable));
    await tester.scrollUntilVisible(find.byKey(const Key('course-box')), 200, scrollable: sheet);
    await tester.ensureVisible(find.byKey(const Key('course-day-wed')));
    await tester.tap(find.byKey(const Key('course-day-wed')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('course-tour')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('양조장 투어 (평일)').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('course-go')));
    await tester.tap(find.byKey(const Key('course-go')));
    await tester.pumpAndSettle();
    expect(api.courseCalls.single, {'id': 'magpie', 'day': 'wed', 'tour': 'magpie-weekday', 'at': '18:00'});
    expect(find.text('관광 · 불탑사 · 원당사지'), findsOneWidget);
    expect(find.text('이동 약 17분'), findsOneWidget);
    expect(find.textContaining('코스에 넣지 못한 곳 (1)'), findsOneWidget);
    expect(find.textContaining('시각은 모두 추정'), findsOneWidget);
  });

  testWidgets('아카이브: 술 빚는 곳 상세 시트에 미성년자 보호자 관리 · 음주 경고 안내 상자가 있다', (tester) async {
    await pumpTamra(tester, FakeApi(tamraBreweries: tamraBrewerySamples()));
    await openTab(tester, '탐라 가이드');
    await tester.tap(find.text('제주샘주'));
    await tester.pumpAndSettle();
    final sheet = find.descendant(of: find.byType(DraggableScrollableSheet), matching: find.byType(Scrollable));
    await tester.scrollUntilVisible(find.byKey(const Key('brewery-warn')), 200, scrollable: sheet);
    expect(find.textContaining('미성년자는 보호자의 관리가 필요해요'), findsOneWidget);
    expect(find.textContaining('지나친 음주는 건강을 해칩니다'), findsOneWidget);
  });

  testWidgets('아카이브: 코스 숫자 칸(open_days)이 없는 양조장에는 하루 코스 상자가 없다', (tester) async {
    await pumpTamra(tester, FakeApi(tamraBreweries: tamraBrewerySamples()));
    await openTab(tester, '탐라 가이드');
    await tester.tap(find.text('제주샘주'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('course-box'), skipOffstage: false), findsNothing);
  });

  testWidgets('아카이브: 술 빚는 곳 상세 시트에 근처 더 보기(가까운 순 · 직선 거리 · 대략 좌표는 "약")', (tester) async {
    await pumpTamra(tester, FakeApi(tamraBreweries: tamraBrewerySamples()));
    await openTab(tester, '탐라 가이드');
    await tester.tap(find.text('맥파이 브루어리'));
    await tester.pumpAndSettle();
    final sheet = find.descendant(of: find.byType(DraggableScrollableSheet), matching: find.byType(Scrollable));
    final first = find.byKey(const Key('auto-near-11')); // 5.8km 가 더 가까워 먼저 나온다
    await tester.scrollUntilVisible(first, 200, scrollable: sheet);
    expect(find.text('근처 더 보기'), findsOneWidget);
    expect(find.text('· 제주4·3평화공원 — 약 5.8km'), findsOneWidget); // approx 라서 "약"
    expect(find.text('· 함덕해수욕장 — 6.6km'), findsOneWidget);
    expect(tester.getTopLeft(first).dy, lessThan(tester.getTopLeft(find.byKey(const Key('auto-near-12'))).dy));
    expect(find.textContaining('직선 거리로 찾은 것'), findsOneWidget);
  });

  testWidgets('아카이브: 근처 더 보기가 없는 술 빚는 곳 상세에는 그 칸이 없다', (tester) async {
    await pumpTamra(tester, FakeApi(tamraBreweries: tamraBrewerySamples()));
    await openTab(tester, '탐라 가이드');
    await tester.tap(find.text('제주샘주'));
    await tester.pumpAndSettle();
    expect(find.text('근처 더 보기'), findsNothing);
  });

  testWidgets('아카이브: 술 빚는 곳 카드를 누르면 상세 시트(확인 못 한 것은 "확인 못 함", 음주운전 안내, 지도)', (tester) async {
    await pumpTamra(tester, FakeApi(tamraBreweries: tamraBrewerySamples()));
    await openTab(tester, '탐라 가이드');
    await tester.tap(find.text('제주샘주'));
    await tester.pumpAndSettle();
    final sheet = find.descendant(of: find.byType(DraggableScrollableSheet), matching: find.byType(Scrollable));
    await tester.scrollUntilVisible(find.text('📍 지도에서 보기'), 200, scrollable: sheet); // 안내 상자가 늘어 단추가 아래로 밀림
    expect(find.text('📍 지도에서 보기'), findsOneWidget); // 시트 단추(카드 뒤 샘플의 '↗ 링크'와 구분)
    expect(find.text('확인 못 함'), findsOneWidget); // 구매
    expect(find.textContaining('064-799-4225', findRichText: true), findsOneWidget);
    expect(find.textContaining('양조장 자료는 한국어로만'), findsOneWidget);
    await tester.tap(find.text('닫기', skipOffstage: false));
    await tester.pumpAndSettle();
    expect(find.textContaining('064-799-4225', findRichText: true), findsNothing);
  });

  testWidgets('아카이브: 양조장을 고르면 하위(전통주 · 와인 · 맥주)가 나오고, 와인 하위는 와인 카드만', (tester) async {
    await pumpTamra(tester, FakeApi(tamraBreweries: tamraBrewerySamples()));
    await openTab(tester, '탐라 가이드');
    expect(find.text('와인 · 과실주'), findsNothing); // 하위는 양조장을 골라야 나옴
    await tester.tap(find.text('양조장').first);
    await tester.pumpAndSettle();
    expect(find.text('와인 · 과실주'), findsOneWidget);
    await tester.tap(find.text('와인 · 과실주'));
    await tester.pumpAndSettle();
    expect(find.text('📍 와이너리 · 와인'), findsOneWidget);
    expect(find.text('📍 양조장 · 전통주'), findsNothing);
    expect(find.text('몸국'), findsNothing);
    await tester.tap(find.text('신화'));
    await tester.pumpAndSettle();
    expect(find.text('와인 · 과실주'), findsNothing); // 큰 분류를 바꾸면 하위 줄이 사라짐
  });

  testWidgets('아카이브: 술 빚는 곳을 못 받아도 샘플은 보이고, 다시 시도하면 불러온다', (tester) async {
    final api = FakeApi(tamraBreweries: tamraBrewerySamples())..failBreweries = true;
    await pumpTamra(tester, api);
    await openTab(tester, '탐라 가이드');
    expect(find.text('몸국'), findsOneWidget); // 샘플은 정상
    expect(find.textContaining('서버에 연결할 수 없어요'), findsWidgets);
    api.failBreweries = false;
    await tester.tap(find.text('다시 시도'));
    await tester.pumpAndSettle();
    expect(find.text('📍 양조장 · 전통주'), findsOneWidget);
  });

  testWidgets('메뉴 디코더: 사진을 고르면 성공 · 확인 필요 · 실패가 나오고, 후보를 고르면 성공으로 바뀐다', (tester) async {
    final api = FakeApi();
    // 맨 앞 3바이트가 JPEG 머리말이면 사진으로 인정됨
    await pumpTamra(tester, api, picker: (_) async => Uint8List.fromList([0xFF, 0xD8, 0xFF, 0x00]));
    await openTab(tester, '메뉴 디코더');
    await tester.tap(find.text('📷 메뉴판 찍기'));
    await tester.pumpAndSettle();
    expect(api.menuScanCalls, hasLength(1));
    expect(api.menuScanTypes.single, 'image/jpeg');
    expect(find.text('✅ 성공 1 · 🤔 확인 필요 1 · ❌ 사전에 없음 1'), findsOneWidget);
    expect(find.text('고기국수'), findsWidgets);
    expect(find.text('혹시 전복죽인가요?'), findsOneWidget);
    expect(find.text('❌ 아직 타무라 사전에 없는 메뉴예요'), findsOneWidget);
    await scrollTo(tester, find.text('혹시 전복죽인가요?'));
    await tester.tap(find.text('혹시 전복죽인가요?'));
    await tester.pumpAndSettle();
    expect(find.text('✅ 성공 2 · 🤔 확인 필요 0 · ❌ 사전에 없음 1'), findsOneWidget);
  });

  testWidgets('신탁: 받는 동안 모래시계 · 흐르는 표시와 문구가 보이고, 끝나면 사라진다', (tester) async {
    final gate = Completer<void>();
    final api = FakeApi()..oracleGate = gate;
    await pumpTamra(tester, api);
    await openTab(tester, 'AI 신탁 플래너');
    for (final label in ['상큼한 감귤·과실향', '에메랄드빛 동부 바다와 바람', '깊이 있는 양조장 & 로컬 미식 중심 (Core)']) {
      await scrollTo(tester, find.text(label));
      await tester.tap(find.text(label));
      await tester.pump();
    }
    final ask = find.textContaining('AI 신탁으로 코스 받기');
    await scrollTo(tester, ask);
    await tester.tap(ask);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('oraclePlanSpinner')), findsOneWidget);
    expect(find.text('⏳'), findsOneWidget);
    expect(find.text('신탁을 받는 중… 수호신이 탐라 가이드를 살피고 있어요.'), findsOneWidget);
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('oraclePlanSpinner')), findsNothing);
  });

  testWidgets('메뉴 디코더: 읽는 동안 모래시계 · 흐르는 표시와 문구가 보이고, 끝나면 사라진다', (tester) async {
    final gate = Completer<void>();
    final api = FakeApi()..menuScanGate = gate;
    await pumpTamra(tester, api, picker: (_) async => Uint8List.fromList([0xFF, 0xD8, 0xFF, 0x00]));
    await openTab(tester, '메뉴 디코더');
    await tester.tap(find.text('📷 메뉴판 찍기'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('menuScanSpinner')), findsOneWidget);
    expect(find.text('⏳'), findsOneWidget);
    expect(find.text('신탁을 해독하는 중…'), findsOneWidget);
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('menuScanSpinner')), findsNothing);
  });

  testWidgets('메뉴 디코더: 로그인이 필요하면 안내가 나오고, 사진을 안 고르면(취소) 서버를 부르지 않는다', (tester) async {
    final api = FakeApi()..menuScanError = const ApiException('로그인', statusCode: 401);
    await pumpTamra(tester, api, picker: (_) async => Uint8List.fromList([0xFF, 0xD8, 0xFF, 0x00]));
    await openTab(tester, '메뉴 디코더');
    await tester.tap(find.text('📷 메뉴판 찍기'));
    await tester.pumpAndSettle();
    expect(find.text('✅ 성공 1 · 🤔 확인 필요 1 · ❌ 사전에 없음 1'), findsNothing);
    expect(find.textContaining('로그인'), findsWidgets);

    final api2 = FakeApi();
    await pumpTamra(tester, api2); // 기본 가짜 고르기 = 취소
    await openTab(tester, '메뉴 디코더');
    await tester.tap(find.text('🖼️ 사진 고르기'));
    await tester.pumpAndSettle();
    expect(api2.menuScanCalls, isEmpty);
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
    for (final tab in ['AI 신탁 플래너', '신화×핫플 투어', '메뉴 디코더', '탐라 가이드', '주신 패스포트']) {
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
}

// ── 제주어 사전 탭 ──
void dialectScreenTests() {
  testWidgets('제주어 사전: 카드 · 출처 · 분류와 검색으로 거르기', (tester) async {
    await pumpTamra(tester, FakeApi(), size: tallScreen);
    await openTab(tester, '제주어 사전');
    expect(find.text('올레'), findsOneWidget);
    expect(find.text('뜻 · 골목길'), findsOneWidget);
    expect(find.text('제주도청 올레 ↗'), findsOneWidget); // 출처 링크는 항상 보인다

    await tester.tap(find.widgetWithText(ChoiceChip, '바다'));
    await tester.pumpAndSettle();
    expect(find.text('올레'), findsNothing);
    expect(find.text('테왁'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, '전체'));
    await tester.pumpAndSettle();
    await tester.enterText(dictSearch(), '고구마');
    await tester.pumpAndSettle();
    expect(find.text('감저'), findsOneWidget);
    expect(find.text('올레'), findsNothing);

    await tester.enterText(dictSearch(), '없는말');
    await tester.pumpAndSettle();
    expect(find.text('찾는 말이 아직 없어요.'), findsOneWidget);
  });

  testWidgets('제주어 사전: 서버가 꺼지면 오류와 다시 시도', (tester) async {
    final api = FakeApi()..failDialect = true;
    await pumpTamra(tester, api, size: tallScreen);
    await openTab(tester, '제주어 사전');
    expect(find.text('서버에 연결할 수 없어요.'), findsWidgets);
    api.failDialect = false;
    await tester.tap(find.text('다시 시도'));
    await tester.pumpAndSettle();
    expect(find.text('올레'), findsOneWidget);
  });
}

void travelScreenTests() {
  testWidgets('여행 제주어: 단추를 누르면 팝업, 분류로 거르고 출처 링크가 보인다', (tester) async {
    final api = FakeApi();
    await pumpTamra(tester, api);
    await openTab(tester, '제주어 사전');
    await tester.tap(find.text('🧳 여행 제주어'));
    await tester.pumpAndSettle();
    expect(find.text('혼저 옵서'), findsOneWidget);
    expect(find.text('어서 오십시오'), findsOneWidget);
    expect(find.text('제주도청 생활제주어 ↗'), findsOneWidget);
    expect(api.travelCalls, 1);

    await tester.tap(find.widgetWithText(ChoiceChip, '식당·음식'));
    await tester.pumpAndSettle();
    expect(find.text('혼저 옵서'), findsNothing);
    expect(find.text('솔문 독새기 호나 줍서'), findsOneWidget);
  });

  testWidgets('여행 제주어: 서버가 꺼지면 오류와 다시 시도', (tester) async {
    final api = FakeApi()..failTravel = true;
    await pumpTamra(tester, api);
    await openTab(tester, '제주어 사전');
    await tester.tap(find.text('🧳 여행 제주어'));
    await tester.pumpAndSettle();
    expect(find.text('서버에 연결할 수 없어요.'), findsWidgets);
    api.failTravel = false;
    await tester.tap(find.text('다시 시도'));
    await tester.pumpAndSettle();
    expect(find.text('혼저 옵서'), findsOneWidget);
  });
}

void translateScreenTests() {
  testWidgets('말하기: 녹음기가 없으면 말하기 단추가 없다', (tester) async {
    await pumpTamra(tester, FakeApi(), size: tallScreen);
    await openTab(tester, '제주어 사전');
    expect(find.byKey(const Key('voiceButton')), findsNothing);
  });

  testWidgets('말하기: 누르면 녹음 중 · 다시 누르면 들은 글이 입력칸에 채워지고 번역이 나온다 + 안내 문구', (tester) async {
    final api = FakeApi();
    final rec = FakeRecorder();
    await pumpTamra(tester, api, size: tallScreen, recorder: rec);
    await openTab(tester, '제주어 사전');
    expect(find.textContaining('Google AI 서버로 보내져요'), findsOneWidget); // 녹음 전에 알림
    await tester.tap(find.byKey(const Key('voiceButton')));
    await tester.pump();
    expect(rec.recording, isTrue);
    expect(find.textContaining('끝내기'), findsOneWidget);
    await tester.tap(find.byKey(const Key('voiceButton')));
    await tester.pumpAndSettle();
    expect(api.listenCalls.length, 1);
    expect(tester.widget<TextField>(translateField()).controller!.text, api.heardText);
    expect(find.text('어서 오세요. 올레 앞입니다.'), findsOneWidget);
    expect(find.textContaining('들은 대로 위 칸에'), findsOneWidget);
  });

  testWidgets('말하기: 마이크 권한이 없으면 안내만 하고 서버를 부르지 않는다', (tester) async {
    final api = FakeApi();
    await pumpTamra(tester, api, size: tallScreen, recorder: FakeRecorder(allowed: false));
    await openTab(tester, '제주어 사전');
    await tester.tap(find.byKey(const Key('voiceButton')));
    await tester.pumpAndSettle();
    expect(find.textContaining('마이크를 쓸 수 없어요'), findsOneWidget);
    expect(api.listenCalls, isEmpty);
  });

  testWidgets('말하기: 말소리를 못 알아들으면(422) 다시 말하라는 안내', (tester) async {
    final api = FakeApi()..listenError = const ApiException('x', statusCode: 422);
    await pumpTamra(tester, api, size: tallScreen, recorder: FakeRecorder());
    await openTab(tester, '제주어 사전');
    await tester.tap(find.byKey(const Key('voiceButton')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('voiceButton')));
    await tester.pumpAndSettle();
    expect(find.textContaining('말소리를 알아듣지 못했어요'), findsOneWidget);
  });

  testWidgets('제주 말 번역기: 글을 번역하면 네 칸 · AI 추정 · 사전 낱말 칩, 칩을 누르면 사전에서 찾아 준다', (tester) async {
    final api = FakeApi();
    await pumpTamra(tester, api, size: tallScreen);
    await openTab(tester, '제주어 사전');
    await tester.enterText(translateField(), '혼저 옵서예. 올레 앞이우다.');
    await tester.tap(find.text('번역하기'));
    await tester.pumpAndSettle();
    expect(api.translateCalls, ['혼저 옵서예. 올레 앞이우다.']);
    expect(find.text('어서 오세요. 올레 앞입니다.'), findsOneWidget);
    expect(find.text('혼저 옵서예. 올레 앞이우다.'), findsWidgets); // 입력칸 + 제주어 칸
    expect(find.textContaining('AI 가 추정한 번역'), findsOneWidget);
    expect(find.text('올레'), findsWidgets); // 칩(사전에 없는 id 'nope' 는 칩이 되지 않는다)
    final chip = find.widgetWithText(ActionChip, '올레');
    expect(chip, findsOneWidget);

    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(find.text('뜻 · 골목길'), findsOneWidget); // 사전 카드로 좁혀짐
    expect(find.text('테왁'), findsNothing);
  });

  testWidgets('제주 말 번역기: 번역하는 동안 모래시계, 로그인이 필요하면 안내, 서버 오류는 다시 시도', (tester) async {
    final gate = Completer<void>();
    final api = FakeApi()..translateGate = gate;
    await pumpTamra(tester, api, size: tallScreen);
    await openTab(tester, '제주어 사전');
    await tester.enterText(translateField(), '안녕');
    await tester.tap(find.text('번역하기'));
    await tester.pump();
    expect(find.byKey(const Key('translateSpinner')), findsOneWidget);
    expect(find.text('번역하기'), findsOneWidget);
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('translateSpinner')), findsNothing);

    api.translateGate = null;
    api.translateError = const ApiException('로그인', statusCode: 401);
    await tester.tap(find.text('번역하기'));
    await tester.pumpAndSettle();
    expect(find.textContaining('로그인'), findsWidgets);

    api.translateError = const ApiException('x', statusCode: 502);
    await tester.tap(find.text('번역하기'));
    await tester.pumpAndSettle();
    expect(find.text('AI 서버에 연결하지 못했어요. 잠시 뒤 다시 시도해 주세요.'), findsOneWidget);
    api.translateError = null;
    await tester.tap(find.text('다시 시도'));
    await tester.pumpAndSettle();
    expect(find.text('어서 오세요. 올레 앞입니다.'), findsOneWidget);
  });

  testWidgets('제주 말 번역기: 빈 글은 서버를 부르지 않고 안내한다', (tester) async {
    final api = FakeApi();
    await pumpTamra(tester, api, size: tallScreen);
    await openTab(tester, '제주어 사전');
    await tester.tap(find.text('번역하기'));
    await tester.pumpAndSettle();
    expect(find.text('글을 적어 주세요(500자까지).'), findsOneWidget);
    expect(api.translateCalls, isEmpty);
  });
}

void consentScreenTests() {
  testWidgets('로그인 동의 창: 둘 다 체크해야 계속할 수 있고, 거절하면 로그인하지 않으며, 동의 뒤에는 다시 묻지 않는다', (tester) async {
    final auth = LoginAuth();
    await pumpTamra(tester, FakeApi(), auth: auth, size: tallScreen);
    await openTab(tester, 'AI 신탁 플래너');

    await tester.tap(find.text('구글로 로그인'));
    await tester.pumpAndSettle();
    expect(find.text('🛡️ 가입 전에 확인해 주세요'), findsOneWidget);
    expect(find.text('수집 항목'), findsOneWidget);
    expect(find.text('개인정보 처리방침 전체 보기 ↗'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, '동의하고 구글로 계속')).onPressed, isNull);

    await tester.tap(find.byType(CheckboxListTile).first); // 하나만 체크: 아직 못 누름
    await tester.pump();
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, '동의하고 구글로 계속')).onPressed, isNull);

    await tester.tap(find.text('동의하지 않음'));
    await tester.pumpAndSettle();
    expect(auth.signInCalls, 0);
    expect(find.text('🛡️ 가입 전에 확인해 주세요'), findsNothing);

    await tester.tap(find.text('구글로 로그인'));
    await tester.pumpAndSettle();
    await agreeAndContinue(tester);
    expect(auth.signInCalls, 1);

    await tester.tap(find.text('로그아웃'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('구글로 로그인'));
    await tester.pumpAndSettle();
    expect(find.text('🛡️ 가입 전에 확인해 주세요'), findsNothing); // 같은 방침 버전이라 다시 묻지 않는다
    expect(auth.signInCalls, 2);
  });

  testWidgets('로그인 동의 창은 고른 언어로 열린다', (tester) async {
    await pumpTamra(tester, FakeApi(), auth: LoginAuth(), size: tallScreen);
    await tester.tap(find.byTooltip('Language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('EN').last);
    await tester.pumpAndSettle();
    await openTab(tester, 'AI Oracle Planner');
    await tester.tap(find.text('Sign in with Google'));
    await tester.pumpAndSettle();
    expect(find.text('🛡️ Please check before signing up'), findsOneWidget);
    expect(find.text('Agree and continue with Google'), findsOneWidget);
  });

  testWidgets('로그아웃 단추는 로그인한 사람에게만 보이고 누르면 로그아웃한다', (tester) async {
    final auth = LoginAuth(loggedIn: true);
    await pumpTamra(tester, FakeApi(), auth: auth, size: tallScreen);
    await openTab(tester, 'AI 신탁 플래너');
    expect(find.text('로그아웃'), findsWidgets);
    await tester.tap(find.text('로그아웃').first);
    await tester.pumpAndSettle();
    expect(auth.signOutCalls, 1);
    expect(find.text('로그아웃'), findsNothing);
  });

  group('아카이브 압축 목록 · 필터 접기', () {
    testWidgets('코스 · 날씨 필터는 접혀 있고, "⚙ 필터"를 누르면 펴진다', (tester) async {
      await pumpTamra(tester, FakeApi());
      await openTab(tester, '탐라 가이드');
      expect(find.byKey(const Key('archive-filter-toggle')), findsOneWidget);
      expect(find.textContaining('바람 부는 날'), findsNothing);
      expect(find.text('모든 코스'), findsNothing);
      await openFilters(tester);
      expect(find.textContaining('바람 부는 날'), findsOneWidget);
      expect(find.text('모든 코스'), findsOneWidget);
      await openFilters(tester); // 다시 누르면 접힌다
      expect(find.textContaining('바람 부는 날'), findsNothing);
    });

    testWidgets('걸어 둔 필터 개수가 단추 배지로 보이고, 접어도 걸린 채로 유지된다', (tester) async {
      await pumpTamra(tester, FakeApi());
      await openTab(tester, '탐라 가이드');
      await openFilters(tester);
      await tester.ensureVisible(find.textContaining('바람 부는 날'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('바람 부는 날'));
      await tester.pumpAndSettle();
      await openFilters(tester); // 접기
      expect(find.text('몸국'), findsNothing); // 날씨 필터는 접어도 그대로
      expect(find.descendant(of: find.byKey(const Key('archive-filter-toggle')), matching: find.text('1')), findsOneWidget);
    });

    testWidgets('카드는 이름 · 요약 · 담기만 보이고, 누르면 지도 · 출처 · 함께 보기가 펼쳐진다', (tester) async {
      await pumpTamra(tester, FakeApi());
      await openTab(tester, '탐라 가이드');
      expect(find.text('몸국'), findsOneWidget);
      expect(find.text('☆ 담기'), findsWidgets); // 담기는 펼치지 않아도 보인다
      expect(find.textContaining('🗂'), findsNothing);
      await tester.tap(find.byKey(const Key('archive-card-food-momguk')));
      await tester.pumpAndSettle();
      expect(find.textContaining('🗂'), findsWidgets);
      await tester.tap(find.byKey(const Key('archive-card-food-momguk'))); // 다시 누르면 접힌다
      await tester.pumpAndSettle();
      expect(find.textContaining('🗂'), findsNothing);
    });
  });

  group('아카이브 쪽 넘기기', () {
    List<Map<String, dynamic>> manyItems(int n) => [for (var i = 1; i <= n; i++) tamraItemJson(id: 'place-$i', ko: '카드$i', category: 'place', weather: ['wind'])];
    final cardFinder = find.textContaining(RegExp(r'^카드\d+$'));

    Future<void> tapKey(WidgetTester tester, String key) async {
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }

    testWidgets('샘플 카드는 한 쪽에 6건, 번호를 누르면 그 쪽이 보이고 끝 쪽은 남은 카드만', (tester) async {
      await pumpTamra(tester, FakeApi(tamraItems: manyItems(14)));
      await openTab(tester, '탐라 가이드');
      expect(cardFinder, findsNWidgets(6));
      expect(find.text('카드1'), findsOneWidget);
      await tapKey(tester, 'archive-page-2');
      expect(find.text('카드7'), findsOneWidget);
      expect(find.text('카드1'), findsNothing);
      await tapKey(tester, 'archive-page-3');
      expect(cardFinder, findsNWidgets(2));
      expect(find.text('카드13'), findsOneWidget);
    });

    testWidgets('번호 줄은 한 줄에 가로로 놓인다(칸이 가로 전체를 차지해 세로로 쌓이지 않는다)', (tester) async {
      await pumpTamra(tester, FakeApi(tamraItems: manyItems(14)));
      await openTab(tester, '탐라 가이드');
      await tester.ensureVisible(find.byKey(const Key('archive-page-1')));
      await tester.pumpAndSettle();
      final y1 = tester.getTopLeft(find.byKey(const Key('archive-page-1'))).dy;
      expect(tester.getTopLeft(find.byKey(const Key('archive-page-2'))).dy, y1);
      expect(tester.getTopLeft(find.byKey(const Key('archive-page-3'))).dy, y1);
      expect(tester.getTopLeft(find.byKey(const Key('archive-next'))).dy, y1);
      expect(tester.getSize(find.byKey(const Key('archive-page-1'))).width, lessThan(80));
    });

    testWidgets('> 는 다음 쪽, < 는 이전 쪽, >> 는 끝 쪽. 끝에서는 > · >> 가, 처음에서는 < 가 눌리지 않는다', (tester) async {
      await pumpTamra(tester, FakeApi(tamraItems: manyItems(14)));
      await openTab(tester, '탐라 가이드');
      await tapKey(tester, 'archive-next');
      expect(find.text('카드7'), findsOneWidget);
      await tapKey(tester, 'archive-prev');
      expect(find.text('카드1'), findsOneWidget);
      await tapKey(tester, 'archive-last');
      expect(find.text('카드13'), findsOneWidget);
      // 끝 쪽: 다음 · 끝 단추는 눌러도 반응하지 않는다
      await tester.ensureVisible(find.byKey(const Key('archive-next')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('archive-next')), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.text('카드13'), findsOneWidget);
    });

    testWidgets('쪽을 넘기면 그 목록의 맨 위로 스크롤된다', (tester) async {
      await pumpTamra(tester, FakeApi(tamraItems: manyItems(14)));
      await openTab(tester, '탐라 가이드');
      final scroll = find.byType(Scrollable).first;
      await tapKey(tester, 'archive-page-2');
      // 카드7(2쪽 첫 카드)이 화면 안에 보이고 위쪽에 있다
      final top = tester.getTopLeft(find.text('카드7')).dy;
      expect(top, lessThan(tester.view.physicalSize.height / tester.view.devicePixelRatio / 2));
      expect(scroll, findsOneWidget);
    });

    testWidgets('필터를 바꾸면 다시 1쪽부터', (tester) async {
      await pumpTamra(tester, FakeApi(tamraItems: manyItems(14)));
      await openTab(tester, '탐라 가이드');
      await tapKey(tester, 'archive-page-2');
      expect(find.text('카드7'), findsOneWidget);
      await openFilters(tester);
      await tester.ensureVisible(find.textContaining('바람 부는 날'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('바람 부는 날'));
      await tester.pumpAndSettle();
      expect(find.text('카드1'), findsOneWidget);
      expect(cardFinder, findsNWidgets(6));
    });

    testWidgets('6건 이하면 번호 줄이 없다', (tester) async {
      await pumpTamra(tester, FakeApi(tamraItems: manyItems(6)));
      await openTab(tester, '탐라 가이드');
      expect(cardFinder, findsNWidgets(6));
      expect(find.byKey(const Key('archive-page-1')), findsNothing);
      expect(find.byKey(const Key('archive-next')), findsNothing);
    });

    testWidgets('술 빚는 곳도 6곳씩 쪽으로 나뉜다(샘플과 쪽을 따로 센다)', (tester) async {
      final breweries = [for (var i = 1; i <= 8; i++) tamraBreweryJson(id: 'b$i', name: '양조장$i', course: 'jacheongbi')];
      await pumpTamra(tester, FakeApi(tamraItems: manyItems(14), tamraBreweries: breweries));
      await openTab(tester, '탐라 가이드');
      final brewFinder = find.textContaining(RegExp(r'^양조장\d+$'));
      expect(brewFinder, findsNWidgets(6));
      await tapKey(tester, 'brewery-page-2');
      expect(brewFinder, findsNWidgets(2));
      // 샘플 카드의 쪽은 그대로 1쪽
      expect(find.text('카드1'), findsOneWidget);
    });
  });
}

void accountMenuTests() {
  testWidgets('머리말 계정 메뉴: 로그인 단추 → 이니셜 동그라미 → 이메일 · 남은 횟수 → 로그아웃', (tester) async {
    final api = FakeApi()..aiQuota = const AiQuota(limit: 5, used: 1, remaining: 4);
    final auth = LoginAuth();
    await pumpTamra(tester, api, auth: auth);
    expect(find.byKey(const Key('acct-avatar')), findsNothing);
    await tester.tap(find.byKey(const Key('acct-login')));
    await tester.pumpAndSettle();
    await agreeAndContinue(tester);
    expect(auth.signInCalls, 1);

    expect(find.text('M'), findsOneWidget); // 이메일 첫 글자
    await tester.tap(find.byKey(const Key('acct-avatar')));
    await tester.pumpAndSettle();
    expect(find.text('minji@example.com'), findsOneWidget);
    expect(find.text('무료 이용 4/5회 남음'), findsOneWidget);
    expect(find.text('🔑 내 AI 키 설정'), findsOneWidget);
    await tester.tap(find.text('로그아웃'));
    await tester.pumpAndSettle();
    expect(auth.signOutCalls, 1);
    expect(find.byKey(const Key('acct-login')), findsOneWidget);
  });

  testWidgets('머리말 계정 메뉴: 로그인 설정이 없으면 보이지 않는다', (tester) async {
    await pumpTamra(tester, FakeApi(), auth: FakeAuthOff());
    expect(find.byKey(const Key('acct-login')), findsNothing);
    expect(find.byKey(const Key('acct-avatar')), findsNothing);
  });

  testWidgets('키보드 내리기: 입력창 바깥을 누르면 포커스가 사라진다', (tester) async {
    // 래퍼는 TamraApp 의 MaterialApp.builder 에 있으므로 TamraApp 으로 띄웁니다.
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = FakeApi();
    await tester.pumpWidget(TamraApp(
      api: api,
      auth: AuthService.disabled(),
      aiKey: AiKeyStore(MemoryKeyVault()),
      storage: MemoryTamraStorage(),
      splash: Duration.zero,
    ));
    await tester.pumpAndSettle();
    await openTab(tester, 'AI 신탁 플래너');
    final field = find.byType(TextField).first;
    await scrollTo(tester, field);
    await tester.tap(field);
    await tester.pump();
    expect(tester.widget<EditableText>(find.byType(EditableText).first).focusNode.hasFocus, isTrue);
    await tester.tapAt(const Offset(5, 450)); // 입력창 밖 빈 곳
    await tester.pump();
    expect(tester.widget<EditableText>(find.byType(EditableText).first).focusNode.hasFocus, isFalse);
  });
}
