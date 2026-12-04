import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../models/dialect.dart';
import '../tamra/tamra_planner.dart' as planner;
import 'safe_notifier.dart';

enum TranslateStatus { idle, loading, done, error }

/// 제주어 글자 번역 한 건의 상태(POST /tamra/dialect/translate). 로그인 · 무료 횟수 규칙은 AI 신탁 · 메뉴판 읽기와 같습니다.
class TamraTranslateController extends ChangeNotifier with SafeNotifier {
  TamraTranslateController({required this.api, this.onFinished});

  final ApiClient api;

  /// 요청이 끝날 때마다(성공 · 실패 모두) 부릅니다. 남은 무료 횟수를 다시 받는 데 씁니다.
  final VoidCallback? onFinished;

  TranslateStatus status = TranslateStatus.idle;
  DialectTranslation? result;
  planner.AiBlock? block; // 로그인 · 횟수 · 분당 제한 · 봇 확인으로 막힌 까닭
  planner.TranslateError? failure; // 그 밖의 오류 갈래
  int wait = 0;
  String? _last; // "다시 시도"가 같은 글을 다시 보내도록
  int _seq = 0;

  /// 글을 번역합니다. 앞뒤 공백을 뺀 글이 비었거나 500자를 넘으면 서버를 부르지 않습니다.
  Future<void> translate(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || text.length > planner.translateMaxChars) {
      _seq++;
      _last = null;
      result = null;
      block = null;
      failure = planner.TranslateError.bad;
      status = TranslateStatus.error;
      notifyListeners();
      return;
    }
    final seq = ++_seq; // 버튼을 빨리 두 번 누르면 늦게 온 앞 요청의 답은 버립니다.
    _last = text;
    status = TranslateStatus.loading;
    block = null;
    failure = null;
    notifyListeners();
    try {
      final r = await api.postTamraDialectTranslate(text);
      if (isDisposed || seq != _seq) return;
      result = r;
      status = TranslateStatus.done;
    } on ApiException catch (e) {
      if (isDisposed || seq != _seq) return;
      result = null;
      block = planner.aiBlockOf(e.statusCode, e.code);
      failure = block == null ? planner.translateErrorOf(e.statusCode) : null;
      wait = planner.waitSeconds(e.retryAfter);
      status = TranslateStatus.error;
    }
    notifyListeners();
    onFinished?.call();
  }

  Future<void> retry() => _last == null ? Future.value() : translate(_last!);

  void clear() {
    _seq++;
    _last = null;
    status = TranslateStatus.idle;
    result = null;
    block = null;
    failure = null;
    notifyListeners();
  }
}
