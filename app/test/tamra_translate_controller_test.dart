// 제주어 글자 번역 컨트롤러: 보내기 전 검사 · 성공 · AI 이용 규칙으로 막힘 · 그 밖의 오류 갈래 · 다시 시도 · 늦게 온 답 버리기.
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/api/api_client.dart';
import 'package:jeju_hanbakwi/controllers/tamra_translate_controller.dart';
import 'package:jeju_hanbakwi/tamra/tamra_planner.dart' as planner;

import 'support.dart';

void voiceTests() {
  test('말하기: 시작하면 녹음 중, 끝내면 소리를 보내 들은 글 · 번역이 오고 끝났다고 알린다', () async {
    var finished = 0;
    final api = FakeApi();
    final rec = FakeRecorder();
    final c = TamraTranslateController(api: api, onFinished: () => finished++, recorder: rec);
    await c.toggleVoice();
    expect(c.stage, VoiceStage.recording);
    expect(rec.recording, isTrue);
    await c.toggleVoice(); // 두 번째 누름 = 끝내기
    expect(c.stage, VoiceStage.idle);
    expect(api.listenCalls.length, 1);
    expect(c.status, TranslateStatus.done);
    expect(c.heard, isTrue);
    expect(c.result!.heard, api.heardText);
    expect(finished, 1);
    c.dispose();
  });

  test('말하기: 마이크 권한이 없으면 서버를 부르지 않고 micDenied', () async {
    final api = FakeApi();
    final c = TamraTranslateController(api: api, recorder: FakeRecorder(allowed: false));
    await c.toggleVoice();
    expect(c.micDenied, isTrue);
    expect(c.stage, VoiceStage.idle);
    expect(c.status, TranslateStatus.error);
    expect(api.listenCalls, isEmpty);
    c.dispose();
  });

  test('말하기: 오류 갈래(422 · 413 · 503 · 502 · 연결 실패)와 AI 이용 규칙 막힘', () async {
    for (final (code, want) in [(422, planner.ListenError.noVoice), (413, planner.ListenError.tooLong), (503, planner.ListenError.notReady), (502, planner.ListenError.aiDown), (500, planner.ListenError.offline)]) {
      final api = FakeApi()..listenError = ApiException('x', statusCode: code);
      final c = TamraTranslateController(api: api, recorder: FakeRecorder());
      await c.toggleVoice();
      await c.stopVoice();
      expect(c.listenFailure, want, reason: '$code');
      expect(c.stage, VoiceStage.idle);
      c.dispose();
    }
    final api = FakeApi()..listenError = const ApiException('로그인', statusCode: 401);
    final c = TamraTranslateController(api: api, recorder: FakeRecorder());
    await c.toggleVoice();
    await c.stopVoice();
    expect(c.block, isNotNull);
    expect(c.listenFailure, isNull);
    c.dispose();
  });

  testWidgets('말하기: 30초가 되면 저절로 끝내고 보낸다', (tester) async {
    final api = FakeApi();
    final c = TamraTranslateController(api: api, recorder: FakeRecorder());
    await c.toggleVoice();
    await tester.pump(const Duration(seconds: 29));
    expect(c.stage, VoiceStage.recording);
    expect(c.secs, 29);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(api.listenCalls.length, 1);
    expect(c.stage, VoiceStage.idle);
    c.dispose();
  });

  test('말하기: 녹음기가 없으면 쓸 수 없다고 알리고 아무 일도 하지 않는다', () async {
    final c = TamraTranslateController(api: FakeApi());
    expect(c.voiceSupported, isFalse);
    await c.toggleVoice();
    expect(c.stage, VoiceStage.idle);
    c.dispose();
  });

  test('말하기: 빈 소리(null)면 noVoice 로 서버를 부르지 않는다', () async {
    final api = FakeApi();
    final rec = FakeRecorder(wav: Uint8List(0));
    final c = TamraTranslateController(api: api, recorder: rec);
    await c.toggleVoice();
    await c.stopVoice();
    expect(c.listenFailure, planner.ListenError.noVoice);
    expect(api.listenCalls, isEmpty);
    c.dispose();
  });
}

void main() {
  voiceTests();
  test('성공하면 네 칸 결과와 사전 낱말 id 가 들어오고, 끝났다고 알린다', () async {
    var finished = 0;
    final api = FakeApi();
    final c = TamraTranslateController(api: api, onFinished: () => finished++);
    await c.translate('  혼저 옵서예  ');
    expect(api.translateCalls, ['혼저 옵서예']); // 앞뒤 공백은 뺀다
    expect(c.status, TranslateStatus.done);
    expect(c.result!.standard, isNotEmpty);
    expect(c.result!.jeju, isNotEmpty);
    expect(c.result!.matched, contains('olle'));
    expect(finished, 1);
  });

  test('빈 글 · 500자 초과는 서버를 부르지 않는다', () async {
    final api = FakeApi();
    final c = TamraTranslateController(api: api);
    await c.translate('   ');
    expect(c.failure, planner.TranslateError.bad);
    await c.translate('가' * 501);
    expect(c.failure, planner.TranslateError.bad);
    expect(api.translateCalls, isEmpty);
    await c.translate('가' * 500);
    expect(api.translateCalls.length, 1); // 500자는 된다
  });

  test('AI 이용 규칙으로 막히면(로그인 · 횟수) block 이 되고 failure 는 비어 있다', () async {
    final api = FakeApi()..translateError = const ApiException('로그인', statusCode: 401);
    final c = TamraTranslateController(api: api);
    await c.translate('안녕');
    expect(c.status, TranslateStatus.error);
    expect(c.block, planner.AiBlock.login);
    expect(c.failure, isNull);
    api.translateError = const ApiException('다 썼어요', statusCode: 429, code: 'quota_exhausted');
    await c.translate('안녕');
    expect(c.block, planner.AiBlock.quotaOut);
  });

  test('그 밖의 오류는 상태 번호로 갈래를 나눈다', () async {
    final api = FakeApi();
    final c = TamraTranslateController(api: api);
    for (final (status, expected) in [
      (422, planner.TranslateError.bad),
      (503, planner.TranslateError.notReady),
      (502, planner.TranslateError.aiDown),
      (null, planner.TranslateError.offline),
    ]) {
      api.translateError = ApiException('x', statusCode: status);
      await c.translate('안녕');
      expect(c.failure, expected, reason: '$status');
      expect(c.block, isNull);
    }
  });

  test('다시 시도하면 같은 글을 다시 보내 성공한다', () async {
    final api = FakeApi()..translateError = const ApiException('x', statusCode: 502);
    final c = TamraTranslateController(api: api);
    await c.translate('안녕');
    api.translateError = null;
    await c.retry();
    expect(api.translateCalls, ['안녕', '안녕']);
    expect(c.status, TranslateStatus.done);
  });

  test('빨리 두 번 누르면 늦게 온 앞 요청의 답은 버린다', () async {
    final api = FakeApi();
    final first = Completer<void>();
    api.translateGate = first;
    final c = TamraTranslateController(api: api);
    final a = c.translate('첫째');
    api.translateGate = null;
    await c.translate('둘째');
    first.complete();
    await a;
    expect(c.status, TranslateStatus.done);
    expect(api.translateCalls, ['첫째', '둘째']);
  });

  test('지우면 처음 상태로 돌아간다', () async {
    final c = TamraTranslateController(api: FakeApi());
    await c.translate('안녕');
    c.clear();
    expect(c.status, TranslateStatus.idle);
    expect(c.result, isNull);
  });
}
