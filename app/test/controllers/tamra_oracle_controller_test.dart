// AI 신탁 플래너 상태(TamraOracleController)를 가짜 서버로 확인합니다: 받는 중 → 결과 / 오류 → 다시 시도 / 지우기.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/api/api_client.dart';
import 'package:jeju_hanbakwi/controllers/tamra_oracle_controller.dart';
import 'package:jeju_hanbakwi/models/tamra.dart';
import 'package:jeju_hanbakwi/tamra/tamra_planner.dart' show AiBlock;

import '../support.dart';

/// 답을 손으로 풀어 주는 가짜 서버(늦게 온 답을 버리는지 보려고).
class SlowApi extends FakeApi {
  final List<Completer<TamraOracle>> waiting = [];

  @override
  Future<TamraOracle> postTamraOracle(Map<String, dynamic> body) {
    oracleCalls.add(body);
    final done = Completer<TamraOracle>();
    waiting.add(done);
    return done.future;
  }
}

/// 서버가 422 와 까닭을 돌려주는 가짜.
class ReasonApi extends FakeApi {
  @override
  Future<TamraOracle> postTamraOracle(Map<String, dynamic> body) async =>
      throw const ApiException('일정에 넣을 수 있는 곳(전통주 · 음식 · 장소)이 없어요.', statusCode: 422);
}

void main() {
  const quiz = {'flavor': 'grain', 'scene': 'halla', 'pace': 'deep', 'note': '', 'lang': 'ko'};

  test('처음은 비어 있고, 받으면 결과(시음 날 · 논알코올 대안)', () async {
    final api = FakeApi();
    final c = TamraOracleController(api: api);
    expect(c.status, OracleStatus.idle);
    final run = c.run(quiz);
    expect(c.status, OracleStatus.loading);
    await run;
    expect(c.status, OracleStatus.done);
    expect(api.oracleCalls.single, quiz);
    final d = c.data!;
    expect(d.byRule, true);
    expect(d.days.single.tasting, true);
    expect(d.days.single.slots.map((s) => s.kind), ['core', 'core', 'light']);
    expect(d.sober.single.itemId, 'spirit-omegi');
    expect(d.itemIndex.keys, containsAll(['food-momguk', 'spirit-omegi', 'place-gimnyeong']));
  });

  test('서버가 꺼지면 오류, 다시 시도는 같은 요청을 다시 보낸다', () async {
    final api = FakeApi()..failOracle = true;
    final c = TamraOracleController(api: api);
    await c.run({'item_ids': ['spirit-omegi'], 'note': '', 'lang': 'ko'});
    expect(c.status, OracleStatus.error);
    expect(c.error, contains('서버에 연결할 수 없어요'));
    expect(c.offline, true);
    api.failOracle = false;
    await c.retry();
    expect(c.status, OracleStatus.done);
    expect(api.oracleCalls, hasLength(2));
    expect(api.oracleCalls.last['item_ids'], ['spirit-omegi']);
  });

  test('서버가 까닭을 알려 준 오류(422)는 offline 이 아니다', () async {
    final api = ReasonApi();
    final c = TamraOracleController(api: api);
    await c.run({'item_ids': ['myth-seolmundae'], 'note': '', 'lang': 'ko'});
    expect(c.status, OracleStatus.error);
    expect(c.offline, false);
    expect(c.error, contains('일정에 넣을 수 있는 곳'));
  });

  test('빨리 두 번 누르면 늦게 온 앞 답은 버리고, 지우면 오가는 답도 버린다', () async {
    final api = SlowApi();
    final c = TamraOracleController(api: api);
    final first = c.run(quiz);
    final second = c.run({'item_ids': ['place-gimnyeong'], 'note': '', 'lang': 'ko'});
    api.waiting[1].complete(TamraOracle.fromJson(tamraOracleJson(ids: ['place-gimnyeong'])));
    await second;
    api.waiting[0].complete(TamraOracle.fromJson(tamraOracleJson()));
    await first;
    expect(c.data!.items.single.id, 'place-gimnyeong');

    final third = c.run(quiz);
    c.clear();
    api.waiting[2].complete(TamraOracle.fromJson(tamraOracleJson()));
    await third;
    expect(c.status, OracleStatus.idle);
    expect(c.data, isNull);
  });

  test('닫힌 뒤에 답이 와도 오류 없이 무시', () async {
    final api = SlowApi();
    final c = TamraOracleController(api: api);
    final run = c.run(quiz);
    c.dispose();
    api.waiting.single.complete(TamraOracle.fromJson(tamraOracleJson()));
    await run;
  });

  test('AI 규칙에 막히면 까닭(block)과 기다릴 초, 끝날 때마다 onFinished', () async {
    final api = FakeApi()
      ..oracleBlock = const ApiException('잦아요', statusCode: 429, code: 'rate_limited', retryAfter: 7);
    var finished = 0;
    final c = TamraOracleController(api: api, onFinished: () => finished++);
    await c.run(quiz);
    expect(c.status, OracleStatus.error);
    expect(c.block, AiBlock.slowDown);
    expect(c.wait, 7);
    expect(finished, 1);

    api.oracleBlock = const ApiException('다 씀', statusCode: 429, code: 'quota_exhausted');
    await c.retry();
    expect(c.block, AiBlock.quotaOut);

    api.oracleBlock = const ApiException('로그인이 필요합니다.', statusCode: 401);
    await c.retry();
    expect(c.block, AiBlock.login);

    api.oracleBlock = null;
    await c.retry();
    expect(c.status, OracleStatus.done);
    expect(c.block, isNull);
    expect(finished, 4);
  });

  test('서버가 꺼진 오류는 AI 규칙 까닭이 아님(block 없음)', () async {
    final c = TamraOracleController(api: FakeApi()..failOracle = true);
    await c.run(quiz);
    expect(c.offline, isTrue);
    expect(c.block, isNull);
  });

  test('STEP 4: 되물으면 횟수 · 문장을 기억하고, 덧붙인 답이면 이어 가고 코스가 나오면 0', () async {
    final api = FakeApi()
      ..oracleExtras.addAll([
        {'type': 'question', 'message': '누구와 함께 가세요?', 'quick_replies': ['혼자', '친구']},
        {'type': 'plan', 'message': '신이 길을 점지합니다.', 'applied': ['친구와']},
      ]);
    final c = TamraOracleController(api: api);
    await c.run({...quiz, 'note': '렌트 안 했어요', 'asked': 0});
    expect(c.askBack!.quickReplies, ['혼자', '친구']);
    expect(c.asked, 1);
    expect(c.askedFor('렌트 안 했어요, 친구'), 1);
    expect(c.askedFor('좋은 데 추천해줘'), 0);
    await c.run({...quiz, 'note': '렌트 안 했어요, 친구', 'asked': 1});
    expect(c.askBack, isNull);
    expect(c.asked, 0);
    expect(c.data!.applied, ['친구와']);
    c.clear();
    expect(c.asked, 0);
  });

  test('언어를 바꾸면 규칙 신탁만 새 언어로 다시 받는다(AI 신탁은 횟수가 줄어 그대로)', () async {
    final api = FakeApi();
    final c = TamraOracleController(api: api);
    await c.run(quiz);
    c.relang('en');
    await Future<void>.delayed(Duration.zero);
    expect(api.oracleCalls.last['lang'], 'en');
    await c.run({...quiz, 'note': '혼자', 'asked': 0});
    final calls = api.oracleCalls.length;
    c.relang('zh');
    await Future<void>.delayed(Duration.zero);
    expect(api.oracleCalls, hasLength(calls));
  });
}
