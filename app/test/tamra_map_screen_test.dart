// TAMRA 3D 지도 화면: 지도 그림(웹뷰)은 가짜로 바꿔 끼우고, 칩 · 정보 카드 · 다녀왔어요 저장 · 상태(오류 · 웹)를 확인합니다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/api/api_client.dart';
import 'package:jeju_hanbakwi/app_scope.dart';
import 'package:jeju_hanbakwi/auth/ai_key_store.dart';
import 'package:jeju_hanbakwi/auth/auth_service.dart';
import 'package:jeju_hanbakwi/auth/favorites_store.dart';
import 'package:jeju_hanbakwi/screens/tamra/tamra_map_screen.dart';
import 'package:jeju_hanbakwi/tamra/tamra_content.dart';

import 'support.dart';

/// 가짜 지도가 마지막으로 받은 상태. 테스트가 "핀을 누른 것처럼" 고를 때도 씁니다.
Map<String, dynamic>? lastMapState;
ValueChanged<String>? tapPin;
VoidCallback? tapEmpty;
VoidCallback? mapError;

Widget fakeMap(BuildContext context, Map<String, dynamic> state, ValueChanged<String> onSelect, VoidCallback onDeselect, VoidCallback onError) {
  lastMapState = state;
  tapPin = onSelect;
  tapEmpty = onDeselect;
  mapError = onError;
  return const ColoredBox(key: Key('fakeMap'), color: Colors.black);
}

Future<void> pumpMap(WidgetTester tester, ApiClient api, {AuthService? auth, TamraLang lang = TamraLang.ko, bool isWeb = false}) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  lastMapState = null;
  final login = auth ?? AuthService.disabled();
  await tester.pumpWidget(AppScope(
    api: api,
    auth: login,
    favorites: FavoritesStore(api: api, auth: login),
    shell: ShellController(),
    aiKey: AiKeyStore(MemoryKeyVault()),
    child: MaterialApp(home: TamraMapScreen(lang: lang, mapBuilder: fakeMap, isWeb: isWeb)),
  ));
  await tester.pumpAndSettle();
}

Future<void> pick(WidgetTester tester, String id) async {
  tapPin!(id);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('장소를 받으면 종류 칩 · 음주운전 안내 · 지도에 핀 3개, 칩을 누르면 그 종류만 지도에 보낸다', (tester) async {
    final api = FakeApi();
    await pumpMap(tester, api);
    expect(find.text('탐라 3D 지도'), findsOneWidget);
    expect(find.text('전체'), findsOneWidget);
    expect(find.text('🍶 술 빚는 곳'), findsOneWidget);
    expect(find.text('🍜 식당'), findsOneWidget);
    expect(find.text('🌙 신화'), findsOneWidget);
    expect(find.textContaining('운전하지 마세요'), findsOneWidget);
    expect(find.textContaining('핀을 누르면 정보가 나와요'), findsOneWidget);
    expect((lastMapState!['places'] as List).length, 3);
    expect(lastMapState!['padBottom'], 330);

    await tester.tap(find.text('🍜 식당'));
    await tester.pumpAndSettle();
    expect(lastMapState!['kind'], 'food');
  });

  testWidgets('핀을 누르면 정보 카드(종류 · 이름 · 주소 · 대략 위치 · 출처), 닫기 · 빈 곳을 누르면 사라진다', (tester) async {
    await pumpMap(tester, FakeApi());
    await pick(tester, 'sol');
    expect(find.byKey(const Key('mapPlaceCard')), findsOneWidget);
    expect(lastMapState!['selected'], 'sol');
    expect(find.text('솔하르방'), findsOneWidget);
    expect(find.textContaining('핀을 누르면 정보가 나와요'), findsNothing); // 카드가 있으면 안내는 숨김

    await tester.tap(find.byKey(const Key('mapCardClose')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('mapPlaceCard')), findsNothing);

    await pick(tester, 'saemju');
    expect(find.text('제주샘주'), findsOneWidget);
    expect(find.textContaining('제주 한경면'), findsOneWidget);
    expect(find.textContaining('064-799-4225'), findsOneWidget);
    expect(find.textContaining('운영 확인'), findsOneWidget); // 방문 상태(open)
    expect(find.textContaining('대표 고소리술'), findsOneWidget);
    expect(find.textContaining('출처'), findsOneWidget);
    tapEmpty!();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('mapPlaceCard')), findsNothing);
  });

  testWidgets('로그인 설정이 없으면 저장할 수 없다는 안내, 로그인 전이면 로그인 단추', (tester) async {
    await pumpMap(tester, FakeApi());
    await pick(tester, 'saemju');
    expect(find.textContaining('저장할 수 없어요'), findsOneWidget);
    expect(find.byKey(const Key('mapVisitButton')), findsNothing);
  });

  testWidgets('로그인 전(설정 있음): 안내 + 구글로 로그인 단추, 다녀왔어요는 없다', (tester) async {
    await pumpMap(tester, FakeApi(), auth: LoginAuth());
    await pick(tester, 'saemju');
    expect(find.textContaining('구글 로그인하면 다녀온 곳을'), findsOneWidget);
    expect(find.byKey(const Key('mapLoginButton')), findsOneWidget);
    expect(find.byKey(const Key('mapVisitButton')), findsNothing);
  });

  testWidgets('로그인하면 내 다녀온 곳 개수 · 다녀왔어요 저장 · 취소, 지도에는 ✓ 상태가 간다', (tester) async {
    final api = FakeApi()..visits = {'saemju'};
    await pumpMap(tester, api, auth: LoginAuth(loggedIn: true));
    expect(find.text('다녀온 곳 1 / 3'), findsOneWidget);
    expect(lastMapState!['visited'], ['saemju']);

    await pick(tester, 'momguk');
    await tester.tap(find.byKey(const Key('mapVisitButton')));
    await tester.pumpAndSettle();
    expect(api.visitCalls, ['PUT momguk']);
    expect(find.text('다녀온 곳 2 / 3'), findsOneWidget);
    expect(find.text('다녀온 곳 (취소)'), findsOneWidget);
    expect(lastMapState!['visited'], ['momguk', 'saemju']);

    await tester.tap(find.byKey(const Key('mapVisitButton')));
    await tester.pumpAndSettle();
    expect(api.visitCalls, ['PUT momguk', 'DELETE momguk']);
    expect(find.text('✓ 다녀왔어요'), findsOneWidget);
  });

  testWidgets('저장이 거절되면 되돌리고 안내 문구', (tester) async {
    final api = FakeApi();
    await pumpMap(tester, api, auth: LoginAuth(loggedIn: true));
    await pick(tester, 'momguk');
    api.visitError = const ApiException('x', statusCode: 500);
    await tester.tap(find.byKey(const Key('mapVisitButton')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('mapSaveFail')), findsOneWidget);
    expect(find.text('✓ 다녀왔어요'), findsOneWidget); // 되돌아감
    expect(lastMapState!['visited'], isEmpty);
  });

  testWidgets('서버가 꺼져 있으면 오류 + 다시 시도, 지도 도구 오류도 안내', (tester) async {
    final api = FakeApi()..failBoard = true;
    await pumpMap(tester, api);
    expect(find.text('장소를 불러오지 못했어요.'), findsOneWidget);
    api.failBoard = false;
    await tester.tap(find.text('다시 시도'));
    await tester.pumpAndSettle();
    expect(find.text('장소를 불러오지 못했어요.'), findsNothing);
    expect(find.text('🍜 식당'), findsOneWidget);
    mapError!();
    await tester.pumpAndSettle();
    expect(find.text('지도 도구를 불러오지 못했어요.'), findsOneWidget);
  });

  testWidgets('불러오는 중에는 안내가 보이고 끝나면 사라진다', (tester) async {
    await pumpMap(tester, FakeApi());
    expect(find.byKey(const Key('mapSpinner')), findsNothing);
  });

  testWidgets('웹 빌드에서는 지도 대신 안내 + 웹에서 열기 단추, 서버는 부르지 않는다', (tester) async {
    final api = FakeApi();
    await pumpMap(tester, api, isWeb: true);
    expect(find.textContaining('휴대폰 앱에서 볼 수 있어요'), findsOneWidget);
    expect(find.text('웹에서 3D 지도 열기'), findsOneWidget);
    expect(find.byKey(const Key('fakeMap')), findsNothing);
    expect(api.boardCalls, 0);
  });

  testWidgets('English 화면: 제목 · 종류 · 개수 문구가 영어', (tester) async {
    await pumpMap(tester, FakeApi(), auth: LoginAuth(loggedIn: true), lang: TamraLang.en);
    expect(find.text('TAMRA 3D Map'), findsOneWidget);
    expect(find.text('🍜 Restaurants'), findsOneWidget);
    expect(find.text('Visited 0 / 3'), findsOneWidget);
  });
}
