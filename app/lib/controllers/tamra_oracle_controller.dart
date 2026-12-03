import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../models/tamra.dart';
import '../tamra/tamra_planner.dart' as planner;
import 'safe_notifier.dart';

enum OracleStatus { idle, loading, done, error }

/// AI 신탁 플래너 한 칸의 상태(POST /tamra/oracle).
/// 신탁 탭(퀴즈로 짜기)과 내 탐라 리스트(담은 것으로 짜기)가 하나씩 따로 가집니다.
class TamraOracleController extends ChangeNotifier with SafeNotifier {
  TamraOracleController({required this.api, this.onFinished});

  final ApiClient api;

  /// 요청이 끝날 때마다(성공 · 실패 모두) 부릅니다. TAMRA 화면이 남은 무료 횟수를 다시 받는 데 씁니다.
  final VoidCallback? onFinished;

  OracleStatus status = OracleStatus.idle;
  TamraOracle? data;
  String error = '';

  /// 서버에 닿지 못했는지(꺼짐 · 주소 틀림). 화면은 이때 그 언어의 "연결할 수 없어요"만 보여 줍니다.
  bool offline = false;

  /// AI 이용 규칙으로 막혔으면 그 까닭(로그인 · 횟수 · 분당 제한 · 봇 확인). 그 밖의 오류는 null.
  planner.AiBlock? block;

  /// [block] 이 slowDown 일 때 "n초 뒤에 다시"의 n.
  int wait = 0;
  Map<String, dynamic>? _last; // "다시 시도"가 같은 요청을 다시 보내도록
  int _seq = 0;

  Future<void> run(Map<String, dynamic> body) async {
    final seq = ++_seq; // 버튼을 빨리 두 번 누르면 늦게 온 앞 요청의 답은 버립니다.
    _last = body;
    status = OracleStatus.loading;
    error = '';
    offline = false;
    block = null;
    notifyListeners();
    try {
      final result = await api.postTamraOracle(body);
      if (isDisposed || seq != _seq) return;
      data = result;
      status = OracleStatus.done;
    } on ApiException catch (e) {
      if (isDisposed || seq != _seq) return;
      data = null;
      error = e.message;
      offline = e.statusCode == null;
      block = planner.aiBlockOf(e.statusCode, e.code);
      wait = planner.waitSeconds(e.retryAfter);
      status = OracleStatus.error;
    }
    notifyListeners();
    onFinished?.call();
  }

  Future<void> retry() => _last == null ? Future.value() : run(_last!);

  /// 결과를 지웁니다("다시 고르기"). 오가는 요청의 답도 버립니다.
  void clear() {
    _seq++;
    status = OracleStatus.idle;
    data = null;
    error = '';
    block = null;
    notifyListeners();
  }
}
