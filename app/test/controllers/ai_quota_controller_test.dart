// AI 버튼 옆 한 줄의 상태(AiQuotaController): 로그인 · 내 키 · 남은 횟수가 바뀌면 다시 받는지 확인합니다.
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/auth/ai_key_store.dart';
import 'package:jeju_hanbakwi/controllers/ai_quota_controller.dart';
import 'package:jeju_hanbakwi/models/tamra.dart';
import 'package:jeju_hanbakwi/tamra/tamra_planner.dart';

import '../support.dart';

void main() {
  const key = 'AIzaUserKey_1234567890-abcdefghij';

  test('로그아웃이면 서버에 묻지 않고 로그인 안내', () async {
    final api = FakeApi();
    final c = AiQuotaController(api: api, auth: LoginAuth(), aiKey: AiKeyStore(MemoryKeyVault()));
    await c.refresh();
    expect(c.view.kind, QuotaKind.login);
    expect(api.quotaCalls, 0);
  });

  test('로그인하면 남은 횟수를 받고, 다 쓰면 out', () async {
    final api = FakeApi()..aiQuota = const AiQuota(limit: 5, used: 3, remaining: 2);
    final auth = LoginAuth();
    final c = AiQuotaController(api: api, auth: auth, aiKey: AiKeyStore(MemoryKeyVault()));
    auth.loggedInNow = true; // 로그인 알림 → 스스로 다시 받음
    await pumpEventQueue();
    expect((c.view.kind, c.view.remaining, c.view.limit), (QuotaKind.free, 2, 5));
    api.aiQuota = const AiQuota(limit: 5, used: 5, remaining: 0);
    await c.refresh();
    expect(c.view.kind, QuotaKind.out);
  });

  test('내 키를 저장하면 "내 키로 이용 중", 로그아웃하면 다시 로그인 안내', () async {
    final api = FakeApi();
    final auth = LoginAuth(loggedIn: true);
    final store = AiKeyStore(MemoryKeyVault());
    final c = AiQuotaController(api: api, auth: auth, aiKey: store);
    await store.save(key);
    await pumpEventQueue();
    expect(c.view.kind, QuotaKind.own);
    auth.loggedInNow = false;
    await pumpEventQueue();
    expect(c.view.kind, QuotaKind.login);
    c.dispose();
  });

  test('서버가 꺼져 있으면 "아직 모름"(한 줄을 숨김)', () async {
    final api = FakeApi()..aiQuota = null;
    final c = AiQuotaController(api: api, auth: LoginAuth(loggedIn: true), aiKey: AiKeyStore(MemoryKeyVault()));
    await c.refresh();
    expect(c.view.kind, QuotaKind.unknown);
  });
}
