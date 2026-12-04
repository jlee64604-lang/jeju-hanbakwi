// TAMRA 지도: 순수 계산 · 장소 모델 · 컨트롤러(불러오기 · 종류 거르기 · 고르기 · 다녀온 곳 저장과 되돌리기 · 로그인 변화).
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/api/api_client.dart';
import 'package:jeju_hanbakwi/controllers/tamra_map_controller.dart';
import 'package:jeju_hanbakwi/models/tamra_board.dart';
import 'package:jeju_hanbakwi/tamra/tamra_map.dart' as m;

import 'support.dart';

void main() {
  final places = BoardList.fromJson(boardJson()).items;

  group('장소 모델 · 순수 계산', () {
    test('장소 모델: 좌표 · 대략 표시 · 없는 값은 null · 출처', () {
      expect(places.length, 3);
      expect(places[0].approx, isFalse);
      expect(places[0].highlight, '고소리술');
      expect(places[0].sources.single.url, 'https://example.com/saemju');
      expect(places[1].tel, isNull);
      expect(places[1].highlight, isNull);
      expect(places[2].approx, isTrue);
      expect(places[2].sources.single.url, isNull);
    });

    test('종류는 있는 것만, 정해진 순서대로', () {
      expect(m.kindsPresent(places), ['brewery', 'food', 'myth']);
      expect(m.kindsPresent([]), isEmpty);
    });

    test('거르기: 빈 값이면 전체', () {
      expect(m.filterByKind(places, 'food').map((p) => p.id), ['momguk']);
      expect(m.filterByKind(places, ''), hasLength(3));
      expect(m.filterByKind(places, 'citrus'), isEmpty);
    });

    test('다녀온 곳 개수는 목록에 없는 id 를 세지 않고, 켜고 끄기는 원래 집합을 바꾸지 않는다', () {
      expect(m.visitedCount(places, {'saemju', 'nope'}), 1);
      final a = {'saemju'};
      expect(m.toggled(a, 'momguk'), {'saemju', 'momguk'});
      expect(m.toggled(a, 'saemju'), isEmpty);
      expect(a, {'saemju'});
    });
  });

  group('TamraMapController', () {
    test('장소를 한 번만 받고, 종류로 거르면 고른 장소가 거른 목록에 없을 때 풀린다', () async {
      final api = FakeApi();
      final c = TamraMapController(api: api, auth: LoginAuth());
      await c.ensureLoaded();
      await c.ensureLoaded();
      expect(api.boardCalls, 1);
      expect(c.status, MapStatus.done);
      expect(c.places.length, 3);
      expect(c.safety, contains('운전'));
      expect(c.kinds, ['brewery', 'food', 'myth']);
      c.select('saemju');
      expect(c.selectedPlace!.name, '제주샘주');
      c.setKind('food');
      expect(c.shown.map((p) => p.id), ['momguk']);
      expect(c.selected, ''); // 거른 목록에 없으면 풀림
      c.dispose();
    });

    test('서버가 꺼져 있으면 error, 다시 시도하면 불러온다', () async {
      final api = FakeApi()..failBoard = true;
      final c = TamraMapController(api: api, auth: LoginAuth());
      await c.ensureLoaded();
      expect(c.status, MapStatus.error);
      api.failBoard = false;
      await c.ensureLoaded();
      expect(c.status, MapStatus.done);
      c.dispose();
    });

    test('로그인 전에는 다녀온 곳을 받지도 저장하지도 않는다', () async {
      final api = FakeApi()..visits = {'saemju'};
      final c = TamraMapController(api: api, auth: LoginAuth());
      await c.ensureLoaded();
      expect(c.visited, isEmpty);
      await c.toggleVisit('momguk');
      expect(api.visitCalls, isEmpty);
      c.dispose();
    });

    test('로그인하면 내 다녀온 곳을 받고, 로그아웃하면 비운다', () async {
      final api = FakeApi()..visits = {'saemju'};
      final auth = LoginAuth();
      final c = TamraMapController(api: api, auth: auth);
      await c.ensureLoaded();
      auth.loggedInNow = true;
      await Future<void>.delayed(Duration.zero);
      expect(c.visited, {'saemju'});
      expect(c.visitedCount, 1);
      auth.loggedInNow = false;
      await Future<void>.delayed(Duration.zero);
      expect(c.visited, isEmpty);
      c.dispose();
    });

    test('다녀왔어요: 먼저 바꾸고 서버에 PUT, 다시 누르면 DELETE', () async {
      final api = FakeApi();
      final c = TamraMapController(api: api, auth: LoginAuth(loggedIn: true));
      await c.ensureLoaded();
      await c.toggleVisit('momguk');
      expect(c.visited, {'momguk'});
      await c.toggleVisit('momguk');
      expect(c.visited, isEmpty);
      expect(api.visitCalls, ['PUT momguk', 'DELETE momguk']);
      expect(c.saveError, isFalse);
      c.dispose();
    });

    test('서버가 거절하면 되돌리고 saveError, 다음에 성공하면 오류가 사라진다', () async {
      final api = FakeApi();
      final c = TamraMapController(api: api, auth: LoginAuth(loggedIn: true));
      await c.ensureLoaded();
      api.visitError = const ApiException('로그인', statusCode: 401);
      await c.toggleVisit('momguk');
      expect(c.visited, isEmpty);
      expect(c.saveError, isTrue);
      api.visitError = null;
      await c.toggleVisit('momguk');
      expect(c.visited, {'momguk'});
      expect(c.saveError, isFalse);
      c.dispose();
    });

    test('다녀온 곳을 못 받아도 지도(장소)는 그대로 보인다', () async {
      final api = FakeApi()..visitError = const ApiException('x', statusCode: 500);
      final c = TamraMapController(api: api, auth: LoginAuth(loggedIn: true));
      await c.ensureLoaded();
      expect(c.status, MapStatus.done);
      expect(c.visited, isEmpty);
      c.dispose();
    });
  });
}
