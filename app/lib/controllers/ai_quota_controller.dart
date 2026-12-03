import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../auth/ai_key_store.dart';
import '../auth/auth_service.dart';
import '../models/tamra.dart';
import '../tamra/tamra_planner.dart' as planner;
import 'safe_notifier.dart';

/// AI 버튼 옆 한 줄("무료 이용 n/5회 남음" · "내 API 키로 이용 중" · 로그인 안내)의 상태.
/// 로그인 · 로그아웃이나 내 키 저장 · 삭제가 일어나면 스스로 다시 받습니다(GET /tamra/ai-quota).
class AiQuotaController extends ChangeNotifier with SafeNotifier {
  AiQuotaController({required this.api, required this.auth, required this.aiKey}) {
    auth.addListener(refresh);
    aiKey.addListener(refresh);
  }

  final ApiClient api;
  final AuthService auth;
  final AiKeyStore aiKey;

  AiQuota? quota;
  int _seq = 0;

  planner.QuotaView get view => planner.quotaView(quota, loggedIn: auth.loggedIn, hasUserKey: aiKey.hasKey);

  /// 남은 횟수를 다시 받습니다. 로그아웃 상태면 묻지 않고 비웁니다. 서버가 꺼져 있으면 "아직 모름"으로 둡니다.
  Future<void> refresh() async {
    final seq = ++_seq; // 로그인 · 키 변경이 겹치면 마지막 답만 씁니다.
    if (!auth.loggedIn) {
      quota = null;
      notifyListeners();
      return;
    }
    notifyListeners(); // 내 키 표시는 서버 답을 기다리지 않고 바로 바꿉니다.
    try {
      final result = await api.getAiQuota();
      if (isDisposed || seq != _seq) return;
      quota = result;
    } on ApiException {
      if (isDisposed || seq != _seq) return;
      quota = null;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    auth.removeListener(refresh);
    aiKey.removeListener(refresh);
    super.dispose();
  }
}
