// 제주어 글자 번역 컨트롤러: 보내기 전 검사 · 성공 · AI 이용 규칙으로 막힘 · 그 밖의 오류 갈래 · 다시 시도 · 늦게 온 답 버리기.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/api/api_client.dart';
import 'package:jeju_hanbakwi/controllers/tamra_translate_controller.dart';
import 'package:jeju_hanbakwi/tamra/tamra_planner.dart' as planner;

import 'support.dart';

void main() {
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
