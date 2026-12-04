// 여행 제주어 컨트롤러: 처음 열 때 한 번만 받고, 분류로 거른다. 서버가 꺼지면 오류, 다시 열면 다시 시도.
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/controllers/tamra_travel_controller.dart';

import 'support.dart';

void main() {
  test('열 때 한 번만 받고, 분류로 거른다', () async {
    final api = FakeApi();
    final c = TamraTravelController(api: api);
    expect(c.status, TravelStatus.idle);
    await c.ensureLoaded();
    await c.ensureLoaded(); // 다시 열어도 서버를 또 부르지 않는다
    expect(api.travelCalls, 1);
    expect(c.status, TravelStatus.done);
    expect(c.shown.length, 3);
    c.setCategory('식당·음식');
    expect(c.shown.map((i) => i.jeju), ['솔문 독새기 호나 줍서']);
  });

  test('서버가 꺼지면 오류이고, 다시 열면 다시 시도한다', () async {
    final api = FakeApi()..failTravel = true;
    final c = TamraTravelController(api: api);
    await c.ensureLoaded();
    expect(c.status, TravelStatus.error);
    api.failTravel = false;
    await c.ensureLoaded();
    expect(c.status, TravelStatus.done);
    expect(api.travelCalls, 2);
  });
}
