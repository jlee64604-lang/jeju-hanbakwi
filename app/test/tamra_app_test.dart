// TAMRA JEJU 전용 앱(TamraApp): 제주 한 바퀴의 하단 탭 없이 TAMRA 화면 하나만 뜬다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/auth/ai_key_store.dart';
import 'package:jeju_hanbakwi/auth/auth_service.dart';
import 'package:jeju_hanbakwi/brand.dart';
import 'package:jeju_hanbakwi/tamra/tamra_storage.dart';
import 'package:jeju_hanbakwi/tamra_app.dart';

import 'support.dart';

void main() {
  testWidgets('앱 이름은 TAMRA JEJU, 하단 탭(홈 · 탐색 · AI 플래너 · 내 여행) 없이 TAMRA 화면이 바로 뜬다', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(TamraApp(api: FakeApi(), auth: AuthService.disabled(), aiKey: AiKeyStore(MemoryKeyVault()), storage: MemoryTamraStorage(), splash: Duration.zero));
    await tester.pumpAndSettle();

    expect(Brand.tamraName, 'TAMRA JEJU');
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).title, 'TAMRA JEJU');
    expect(find.text('TAMRA JEJU'), findsWidgets); // TAMRA 화면 머리말
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(NavigationRail), findsNothing);
    for (final label in ['홈', '탐색', 'AI 플래너', '기업 주제', '내 여행']) {
      expect(find.text(label), findsNothing, reason: label);
    }
    expect(find.text('제주어 사전'), findsOneWidget); // TAMRA 탭은 그대로
  });
}
