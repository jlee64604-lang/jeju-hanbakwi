// 시작 화면: 병 속 한라산이 차오른 뒤 사라지고 TAMRA 화면이 남는다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/auth/ai_key_store.dart';
import 'package:jeju_hanbakwi/auth/auth_service.dart';
import 'package:jeju_hanbakwi/screens/tamra/tamra_splash.dart';
import 'package:jeju_hanbakwi/tamra/tamra_storage.dart';
import 'package:jeju_hanbakwi/tamra_app.dart';

import 'support.dart';

Widget _app({Duration splash = const Duration(milliseconds: 2800)}) =>
    TamraApp(api: FakeApi(), auth: AuthService.disabled(), aiKey: AiKeyStore(MemoryKeyVault()), storage: MemoryTamraStorage(), splash: splash);

void main() {
  void bigScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('처음에는 시작 화면이 TAMRA 화면 위를 덮고, 시간이 지나면 걷힌다', (tester) async {
    bigScreen(tester);
    await tester.pumpWidget(_app());
    expect(find.byKey(const Key('tamra-splash')), findsOneWidget);
    expect(find.byType(TamraSplash), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1000)); // 아직 차오르는 중
    expect(find.byKey(const Key('tamra-splash')), findsOneWidget);

    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('tamra-splash')), findsNothing);
    expect(find.text('제주어 사전'), findsOneWidget);
  });

  testWidgets('시간을 0 으로 주면 시작 화면 없이 바로 TAMRA 화면', (tester) async {
    bigScreen(tester);
    await tester.pumpWidget(_app(splash: Duration.zero));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tamra-splash')), findsNothing);
    expect(find.text('제주어 사전'), findsOneWidget);
  });

  testWidgets('움직임 줄이기 설정이면 차오르는 모습을 건너뛰고 짧게만 보인다', (tester) async {
    bigScreen(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(_app());
    expect(find.byKey(const Key('tamra-splash')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 800)); // 700ms 안에 끝남
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('tamra-splash')), findsNothing);
  });

  test('차오른 정도 0 → 빈 병, 1 → 가득: 다시 그릴 때만 shouldRepaint', () {
    expect(TamraFillPainter(0.5).shouldRepaint(TamraFillPainter(0.5)), isFalse);
    expect(TamraFillPainter(0.5).shouldRepaint(TamraFillPainter(0.6)), isTrue);
  });
}
