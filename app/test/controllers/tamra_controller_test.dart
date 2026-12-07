import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/controllers/tamra_archive_controller.dart';
import 'package:jeju_hanbakwi/controllers/tamra_controller.dart';
import 'package:jeju_hanbakwi/models/tamra.dart';
import 'package:jeju_hanbakwi/tamra/tamra_content.dart';
import 'package:jeju_hanbakwi/tamra/tamra_storage.dart';

import '../support.dart';

/// 읽기 · 쓰기가 모두 막힌 저장소(웹의 시크릿 창처럼).
class BrokenStorage implements TamraStorage {
  @override
  Future<String?> read(String key) => Future.error(Exception('막힘'));

  @override
  Future<void> write(String key, String value) => Future.error(Exception('막힘'));
}

void main() {
  group('TamraController', () {
    test('언어 · 스탬프 · 리스트를 저장하고, 새로 켜면 다시 꺼낸다', () async {
      final storage = MemoryTamraStorage();
      final c = TamraController(storage: storage);
      await c.load();
      c.setLang(TamraLang.en);
      c.toggleStamp(0);
      c.toggleSaved(TamraItem.fromJson(tamraItemJson()));
      await Future<void>.delayed(Duration.zero);

      final again = TamraController(storage: storage);
      await again.load();
      expect(again.lang, TamraLang.en);
      expect(again.stamps[again.courseId], [true, false, false]);
      expect(again.myList.single.id, 'food-momguk');
    });

    test('저장된 값이 망가졌거나 저장소가 막혀도 빈 값으로 시작한다', () async {
      final storage = MemoryTamraStorage()
        ..values['stamps'] = 'not json'
        ..values['mylist'] = jsonEncode([{'id': 'ok', 'name': {'ko': '우도'}}, 'bad'])
        ..values['lang'] = 'xx';
      final c = TamraController(storage: storage);
      await c.load();
      expect(c.stamps, isEmpty);
      expect(c.myList.map((x) => x.id), ['ok']); // 망가진 줄만 버림
      expect(c.lang, TamraLang.ko);

      final broken = TamraController(storage: BrokenStorage());
      await broken.load();
      broken.toggleStamp(1); // 쓰기가 실패해도 화면 상태는 바뀜
      expect(broken.currentStamps, [false, true, false]);
    });

    test('신탁: 셋을 다 골라야 요청을 만들고, 자유 입력 · 칩 · 언어가 함께 실린다', () {
      final c = TamraController(storage: MemoryTamraStorage());
      c.pick('flavor', 'grain');
      expect(c.oracleRequest(), isNull);
      expect(c.needAll, true);
      c.pick('scene', 'east');
      c.pick('pace', 'balance');
      c.setNote('  부모님과  ');
      c.addChip('비 오는 날');
      c.setLang(TamraLang.zhTw);
      expect(c.oracleRequest(), {'flavor': 'grain', 'scene': 'east', 'pace': 'balance', 'note': '부모님과, 비 오는 날', 'lang': 'zh', 'asked': 0});
      expect(c.needAll, false);
      c.resetOracle();
      expect(c.answers.values.every((v) => v == null), true);
      expect(c.note, '부모님과, 비 오는 날'); // 다시 골라도 적어 둔 조건은 남김
    });

    test('리스트로 짜기: 담은 것이 없으면 null, 있으면 담은 id 와 자유 입력', () {
      final c = TamraController(storage: MemoryTamraStorage());
      expect(c.listRequest(), isNull);
      c.toggleSaved(TamraItem.fromJson(tamraItemJson(id: 'spirit-omegi', category: 'spirit')));
      c.setNote('2박 3일');
      expect(c.listRequest(), {'item_ids': ['spirit-omegi'], 'note': '2박 3일', 'lang': 'ko'});
    });

    test('스탬프는 지금 고른 코스에만 찍히고, 처음부터 누르면 그 코스만 지운다', () {
      final c = TamraController(storage: MemoryTamraStorage());
      c.toggleStamp(2);
      c.selectCourse('jacheongbi');
      c.toggleStamp(0);
      c.resetStamps();
      expect(c.stamps['seolmundae'], [false, false, true]);
      expect(c.stamps['jacheongbi'], [false, false, false]);
      c.selectCourse('없는 코스');
      expect(c.courseId, 'jacheongbi');
    });
  });

  group('TamraArchiveController', () {
    test('처음에는 전체를 받고, 필터를 바꾸면 그 조건으로 다시 받는다', () async {
      final api = FakeApi();
      final a = TamraArchiveController(api: api);
      await a.load();
      expect(a.status, ArchiveStatus.done);
      expect(a.items, hasLength(3));
      expect(a.index.keys, containsAll(['food-momguk', 'spirit-omegi']));

      await a.setWeather('wind');
      expect(api.tamraCalls.last, {'category': '', 'course': '', 'weather': 'wind'});
      expect(a.items.map((i) => i.id), ['place-gimnyeong']);
    });

    test('필터를 건 채로 처음 받으면 함께 보기용 전체 목록도 한 번 받는다', () async {
      final api = FakeApi();
      final a = TamraArchiveController(api: api)..category = 'food';
      await a.load();
      expect(api.tamraCalls, hasLength(2));
      expect(a.index, hasLength(3));
    });

    test('서버가 꺼지면 오류 상태, 다시 켜지면 불러온다', () async {
      final api = FakeApi(failTamra: true);
      final a = TamraArchiveController(api: api);
      await a.load();
      expect(a.status, ArchiveStatus.error);
      expect(a.error, contains('서버에 연결할 수 없어요'));
      api.failTamra = false;
      await a.load();
      expect(a.status, ArchiveStatus.done);
    });

    test('술 빚는 곳은 따로 받고, 한쪽이 실패해도 다른 쪽은 그대로다', () async {
      final api = FakeApi(tamraBreweries: tamraBrewerySamples())..failBreweries = true;
      final a = TamraArchiveController(api: api);
      await a.load();
      await a.loadBreweries();
      expect(a.status, ArchiveStatus.done); // 샘플은 정상
      expect(a.breweryStatus, ArchiveStatus.error);
      expect(a.breweryError, contains('서버에 연결할 수 없어요'));

      api.failBreweries = false;
      await a.loadBreweries();
      expect(a.breweryStatus, ArchiveStatus.done);
      expect(a.breweries, hasLength(3));
      expect(a.breweryNotice, '확인한 내용입니다.');
      expect(a.breweryChecked, '2026-12-04');
    });

    test('술 빚는 곳 묶음은 전체 · 전통주에서만 보이고, 코스로 거른다', () async {
      final a = TamraArchiveController(api: FakeApi(tamraBreweries: tamraBrewerySamples()));
      await a.loadBreweries();
      expect(a.shownBreweries.map((b) => b.id), ['saemju', 'wine1950', 'magpie']); // 전체
      await a.setCategory('maker');
      expect(a.shownBreweries.map((b) => b.id), ['saemju', 'wine1950', 'magpie']); // 양조장 · 하위 전체
      await a.setSub('spirit');
      expect(a.shownBreweries.map((b) => b.id), ['saemju']); // 전통주 · 소주만
      await a.setSub('winery');
      expect(a.shownBreweries.map((b) => b.id), ['wine1950']);
      expect(a.items, isEmpty); // 샘플 없는 하위: 서버를 부르지 않음
      await a.setCategory('maker');
      expect(a.sub, ''); // 큰 분류를 다시 고르면 하위는 전체로
      await a.setCategory('myth');
      expect(a.showsBreweries, isFalse);
      expect(a.shownBreweries, isEmpty);
      await a.setCategory('');
      await a.setCourse('yeongdeung');
      expect(a.shownBreweries.map((b) => b.id), ['wine1950', 'magpie']);
    });

    test('함께 보기로 목록 밖 항목을 찾으면 필터를 풀고 다시 받는다', () async {
      final a = TamraArchiveController(api: FakeApi());
      await a.setCategory('food');
      await a.reveal('spirit-omegi');
      expect(a.category, '');
      expect(a.items.map((i) => i.id), contains('spirit-omegi'));
    });

    test('쪽 넘기기: 6건씩 나뉘고, 필터를 바꾸면 1쪽으로, 함께 보기는 그 카드가 있는 쪽으로 넘긴다', () async {
      final many = [for (var i = 1; i <= 14; i++) tamraItemJson(id: 'place-$i', ko: '카드$i', category: 'place')];
      final a = TamraArchiveController(api: FakeApi(tamraItems: many));
      await a.load();
      expect((a.itemPage, a.itemPages, a.visibleItems.length), (1, 3, 6));
      a.goItemPage(3);
      expect(a.visibleItems.map((i) => i.id), ['place-13', 'place-14']);
      a.goItemPage(99); // 범위 밖은 끝 쪽으로
      expect(a.itemPage, 3);
      await a.reveal('place-8'); // 목록 안이지만 다른 쪽
      expect(a.itemPage, 2);
      expect(a.visibleItems.map((i) => i.id), contains('place-8'));
      await a.setWeather(''); // 필터를 (다시) 걸면 1쪽부터
      expect(a.itemPage, 1);
    });
  });
}
