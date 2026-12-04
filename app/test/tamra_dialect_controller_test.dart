// 제주어 사전 컨트롤러: 한 번 받아 두고 분류 · 검색으로 거른다(서버를 다시 부르지 않음). 서버가 꺼지면 오류.
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/controllers/tamra_dialect_controller.dart';

import 'support.dart';

void main() {
  test('불러오면 낱말 · 안내문이 차고, 거르기는 서버를 다시 부르지 않는다', () async {
    final api = FakeApi();
    final c = TamraDialectController(api: api);
    expect(c.status, DialectStatus.loading);
    await c.load();
    expect(c.status, DialectStatus.done);
    expect(c.shown.length, 4);
    expect(c.notice, isNotEmpty);
    c.setGroup('바다');
    expect(c.shown.map((i) => i.word), ['숨비소리', '테왁']);
    c.setQuery('테왁');
    expect(c.shown.map((i) => i.word), ['테왁']);
    expect(api.dialectCalls, 1);
  });

  test('서버가 꺼지면 오류가 되고 다시 시도하면 불러온다', () async {
    final api = FakeApi()..failDialect = true;
    final c = TamraDialectController(api: api);
    await c.load();
    expect(c.status, DialectStatus.error);
    expect(c.shown, isEmpty);
    api.failDialect = false;
    await c.load();
    expect(c.status, DialectStatus.done);
  });
}
