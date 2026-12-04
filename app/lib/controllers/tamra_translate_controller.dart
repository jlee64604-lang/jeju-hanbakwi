import 'dart:async';

import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../audio/voice_recorder.dart';
import '../models/dialect.dart';
import '../tamra/tamra_planner.dart' as planner;
import 'safe_notifier.dart';

enum TranslateStatus { idle, loading, done, error }

/// 말하기 녹음 단계.
enum VoiceStage { idle, recording, processing }

/// 제주어 글자 번역 한 건의 상태(POST /tamra/dialect/translate). 로그인 · 무료 횟수 규칙은 AI 신탁 · 메뉴판 읽기와 같습니다.
class TamraTranslateController extends ChangeNotifier with SafeNotifier {
  TamraTranslateController({required this.api, this.onFinished, this.recorder});

  final ApiClient api;

  /// 말하기(마이크) 녹음기. 없으면 말하기를 쓰지 않습니다.
  final VoiceRecorder? recorder;

  /// 요청이 끝날 때마다(성공 · 실패 모두) 부릅니다. 남은 무료 횟수를 다시 받는 데 씁니다.
  final VoidCallback? onFinished;

  TranslateStatus status = TranslateStatus.idle;
  DialectTranslation? result;
  planner.AiBlock? block; // 로그인 · 횟수 · 분당 제한 · 봇 확인으로 막힌 까닭
  planner.TranslateError? failure; // 그 밖의 오류 갈래
  int wait = 0;
  String? _last; // "다시 시도"가 같은 글을 다시 보내도록
  int _seq = 0;

  // ---- 말하기 ----
  VoiceStage stage = VoiceStage.idle;
  int secs = 0; // 녹음한 지 몇 초
  bool micDenied = false; // 마이크 권한이 없음
  bool heard = false; // 결과가 말하기에서 왔음("들은 대로 적었어요" 안내용)
  planner.ListenError? listenFailure;
  Timer? _timer;

  bool get voiceSupported => recorder?.supported ?? false;

  /// 말하기 단추: 쉬는 중이면 녹음을 시작하고, 녹음 중이면 끝내고 번역합니다.
  Future<void> toggleVoice() async {
    if (stage == VoiceStage.recording) return stopVoice();
    if (stage != VoiceStage.idle || recorder == null) return;
    final ok = await recorder!.start();
    if (isDisposed) return;
    if (!ok) {
      micDenied = true;
      status = TranslateStatus.error;
      block = null;
      failure = null;
      listenFailure = null;
      result = null;
      notifyListeners();
      return;
    }
    micDenied = false;
    stage = VoiceStage.recording;
    secs = 0;
    status = TranslateStatus.idle;
    result = null;
    block = null;
    failure = null;
    listenFailure = null;
    heard = false;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      secs++;
      if (secs >= planner.voiceMaxSeconds) {
        stopVoice();
      } else {
        notifyListeners();
      }
    });
    notifyListeners();
  }

  /// 녹음을 끝내고 서버에 보내 번역합니다. 소리는 변수에만 잠깐 두고 저장하지 않습니다.
  Future<void> stopVoice() async {
    if (stage != VoiceStage.recording) return;
    _timer?.cancel();
    final seq = ++_seq;
    stage = VoiceStage.processing;
    status = TranslateStatus.loading;
    notifyListeners();
    final wav = await recorder!.stop();
    if (isDisposed || seq != _seq) return;
    if (wav == null || wav.isEmpty) {
      _voiceFail(listen: planner.ListenError.noVoice);
      return;
    }
    try {
      final r = await api.postTamraDialectListen(wav);
      if (isDisposed || seq != _seq) return;
      result = r;
      heard = true;
      status = TranslateStatus.done;
      stage = VoiceStage.idle;
    } on ApiException catch (e) {
      if (isDisposed || seq != _seq) return;
      block = planner.aiBlockOf(e.statusCode, e.code);
      wait = planner.waitSeconds(e.retryAfter);
      _voiceFail(listen: block == null ? planner.listenErrorOf(e.statusCode) : null);
      return;
    }
    notifyListeners();
    onFinished?.call();
  }

  void _voiceFail({planner.ListenError? listen}) {
    result = null;
    failure = null;
    listenFailure = listen;
    stage = VoiceStage.idle;
    status = TranslateStatus.error;
    notifyListeners();
    onFinished?.call();
  }

  @override
  void dispose() {
    _timer?.cancel();
    recorder?.cancel();
    recorder?.dispose();
    super.dispose();
  }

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
    heard = false;
    micDenied = false;
    listenFailure = null;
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
