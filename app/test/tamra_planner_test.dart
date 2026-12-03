// TAMRA 계산(lib/tamra/tamra_planner.dart)을 화면 없이 확인합니다.
// 웹 web/src/lib/tamraPlanner.test.ts 와 같은 경우를 옮겨, 웹과 앱이 같은 답을 내는지 봅니다.
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/models/tamra.dart';
import 'package:jeju_hanbakwi/tamra/tamra_content.dart';
import 'package:jeju_hanbakwi/tamra/tamra_planner.dart';

import 'support.dart';

TamraItem item(String id, String ko, {TamraLocation? location, String category = 'place', List<String> related = const []}) =>
    TamraItem.fromJson(tamraItemJson(id: id, ko: ko, category: category, location: location, related: related));

TamraSaved saved(String id, String ko, {TamraLocation? location, String category = 'place'}) =>
    TamraSaved.of(item(id, ko, location: location, category: category));

void main() {
  group('조사와 카드 문장', () {
    test('받침에 따라 로/으로', () {
      expect(ro('성산일출봉'), '으로');
      expect(ro('우도'), '로');
      expect(ro('제주돌문화공원'), '으로');
      expect(ro('용두암'), '으로');
      expect(ro('서울'), '로'); // ㄹ 받침
      expect(ro('Udo'), '(으)로');
      expect(ro(''), '(으)로');
    });

    test('기사님 카드와 주문 카드', () {
      expect(taxiLine('우도'), '기사님, 우도로 가 주세요.');
      expect(orderLine('몸국', 2, '인분'), '몸국 2인분 주세요.');
      expect(orderLine('오메기술', 0, '병'), '오메기술 1병 주세요.');
      expect(orderLine('오메기술', 12, '병'), '오메기술 9병 주세요.');
    });
  });

  group('내 탐라 리스트', () {
    test('담고 다시 누르면 빠지며 원래 목록은 그대로', () {
      final udo = item('place-udo', '우도', location: const TamraLocation(33.5, 126.95));
      final empty = <TamraSaved>[];
      final one = toggleSaved(empty, udo);
      expect(one.map((x) => x.id), ['place-udo']);
      expect(empty, isEmpty);
      expect(isSaved(one, 'place-udo'), true);
      expect(toggleSaved(one, udo), isEmpty);
    });

    test('저장하는 것은 이름 · 위치 등 필요한 것만(JSON 으로 저장 · 복원)', () {
      final x = TamraSaved.of(item('food-momguk', '몸국', related: ['spirit-omegi']));
      expect(x.toJson(), {
        'id': 'food-momguk',
        'category': 'place',
        'course': 'yeongdeung',
        'name': {'ko': '몸국', 'en': '몸국', 'zh': '몸국'},
        'location': null,
      });
      expect(TamraSaved.fromJson(x.toJson()).name.ko, '몸국');
    });
  });

  group('구글 지도 주소', () {
    test('비어 있으면 주소 없음', () {
      final r = mapsUrl([]);
      expect([r.url, r.count, r.skipped], [null, 0, 0]);
    });

    test('한 곳이면 검색, 위치가 없으면 이름으로', () {
      final r = mapsUrl([saved('food-momguk', '몸국')]);
      expect(r.count, 1);
      expect(r.url!.path, '/maps/search/');
      expect(r.url!.queryParameters['query'], '몸국 제주');
    });

    test('여러 곳이면 길찾기: 마지막이 목적지, 나머지는 거쳐 가는 곳', () {
      final r = mapsUrl([
        saved('a', '우도', location: const TamraLocation(33.5, 126.95)),
        saved('b', '몸국'),
        saved('c', '성산일출봉', location: const TamraLocation(33.46, 126.94)),
      ]);
      expect(r.url!.path, '/maps/dir/');
      expect(r.url!.queryParameters['destination'], '33.46,126.94');
      expect(r.url!.queryParameters['waypoints'], '33.5,126.95|몸국 제주');
      expect(r.url!.queryParameters['travelmode'], 'transit');
    });

    test('위치가 없는 신화는 지도에서 빼고, 신화만 있으면 주소 없음', () {
      final myth = saved('myth-seolmundae', '설문대할망', category: 'myth');
      expect(mapsUrl([myth]).url, isNull);
      final r = mapsUrl([myth, saved('food-momguk', '몸국', category: 'food')]);
      expect(r.count, 1);
      expect(r.url!.queryParameters['query'], '몸국 제주');
    });

    test('10곳이 넘으면 앞의 10곳만 넣고 뺀 수를 알려 준다', () {
      final r = mapsUrl([for (var i = 0; i < 12; i++) saved('p$i', '곳$i')]);
      expect([r.count, r.skipped], [maxMapStops, 2]);
    });
  });

  group('함께 보기 · 기념 카드', () {
    test('함께 보기는 목록에 있는 항목만', () {
      final omegi = item('spirit-omegi', '오메기술');
      final momguk = item('food-momguk', '몸국', related: ['spirit-omegi', 'nope']);
      expect(relatedItems(momguk, {'spirit-omegi': omegi}).map((x) => x.id), ['spirit-omegi']);
      expect(relatedItems(item('x', 'x'), {}), isEmpty);
    });

    test('스탬프를 찍은 코스만, 찍은 곳만 적는다', () {
      final record = stampRecord(
        {'seolmundae': [true, false, true], 'yeongdeung': [false, false, false]},
        tamraCourses,
        TamraLang.ko,
      );
      final seol = courseById('seolmundae')!.text(TamraLang.ko);
      expect(record.total, 2);
      expect(record.rows.single.deity, '설문대할망');
      expect(record.rows.single.visited, [seol.spirit, seol.place]);
      expect(stampRecord({}, tamraCourses, TamraLang.en).rows, isEmpty);
    });

  });

  group('AI 신탁 플래너 요청 (웹 planner.js 와 같은 규칙)', () {
    test('자유 입력은 한 줄로 다듬고 200자까지', () {
      expect(cleanNote('  운전   못\n해요 '), '운전 못 해요');
      expect(cleanNote(null), '');
      expect(cleanNote('가' * 250).length, noteMax);
    });

    test('칩은 끝에 쉼표로 붙이고, 이미 있으면 그대로', () {
      expect(addNoteChip('', '부모님과'), '부모님과');
      expect(addNoteChip('운전 못 해요', '부모님과'), '운전 못 해요, 부모님과');
      expect(addNoteChip('운전 못 해요, 부모님과', '부모님과'), '운전 못 해요, 부모님과');
    });

    test('퀴즈 요청: 셋을 다 골라야 하고 언어는 서버 언어(ko · zh · en)로', () {
      expect(oracleRequest({'flavor': 'citrus', 'scene': 'west', 'pace': null}, '', TamraLang.ko), isNull);
      expect(
        oracleRequest({'flavor': 'citrus', 'scene': 'west', 'pace': 'deep'}, ' 2박 3일 ', TamraLang.zhTw),
        {'flavor': 'citrus', 'scene': 'west', 'pace': 'deep', 'note': '2박 3일', 'lang': 'zh'},
      );
    });

    test('리스트 요청: 비었으면 null, 30개까지만', () {
      expect(listRequest([], '', TamraLang.en), isNull);
      final many = [for (var i = 0; i < 35; i++) saved('place-$i', '곳$i')];
      final body = listRequest(many, '', TamraLang.en)!;
      expect((body['item_ids'] as List).length, maxListIds);
      expect(body['lang'], 'en');
    });

    test('하루 대중교통 길찾기: 그날 칸의 항목만, 목록에 없는 id 는 뺀다', () {
      final udo = item('place-udo', '우도', location: const TamraLocation(33.5, 126.95));
      final omegi = item('spirit-omegi', '오메기술', category: 'spirit');
      final day = TamraOracleDay.fromJson({
        'day': 1,
        'tasting': true,
        'slots': [
          {'time': '11:00', 'kind': 'core', 'item_id': 'spirit-omegi', 'title': '오메기술', 'reason': ''},
          {'time': '14:30', 'kind': 'light', 'item_id': 'place-udo', 'title': '우도', 'reason': ''},
          {'time': '16:00', 'kind': 'light', 'item_id': '없는-id', 'title': '?', 'reason': ''},
        ],
      });
      final link = dayMaps(day, {'place-udo': udo, 'spirit-omegi': omegi});
      expect(link.count, 2);
      expect(link.url!.queryParameters['travelmode'], 'transit');
      expect(link.url!.queryParameters['destination'], '33.5,126.95');
    });
  });

  test('세 코스 · 네 음식 모두 세 언어 글이 있다', () {
    for (final c in tamraCourses) {
      for (final lang in TamraLang.values) {
        expect(c.texts[lang], isNotNull, reason: '${c.id} ${lang.code}');
        expect(c.text(lang).steps, hasLength(3));
      }
    }
    for (final d in tamraDishes) {
      for (final lang in TamraLang.values) {
        expect(d.texts[lang], isNotNull, reason: '${d.korean} ${lang.code}');
      }
    }
  });

  group('메뉴판 사진 읽기', () {
    test('사진 종류는 파일 앞부분으로 알아낸다(jpeg · png · webp 만)', () {
      expect(imageMediaType([0xFF, 0xD8, 0xFF, 0xE0, 1, 2]), 'image/jpeg');
      expect(imageMediaType([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A]), 'image/png');
      expect(imageMediaType([...'RIFF'.codeUnits, 0, 0, 0, 0, ...'WEBP'.codeUnits]), 'image/webp');
      expect(imageMediaType([...'RIFF'.codeUnits, 0, 0, 0, 0, ...'WAVE'.codeUnits]), isNull);
      expect(imageMediaType('GIF89a'.codeUnits), isNull);
      expect(imageMediaType([0xFF]), isNull);
      expect(imageMediaType([]), isNull);
    });

    test('서버 응답 코드 → 까닭', () {
      expect(menuScanError(422), MenuScanError.retake);
      expect(menuScanError(413), MenuScanError.tooLarge);
      expect(menuScanError(503), MenuScanError.notReady);
      expect(menuScanError(502), MenuScanError.aiDown);
      expect(menuScanError(null), MenuScanError.offline);
      expect(menuScanError(500), MenuScanError.offline);
      expect(photoMaxSide, 1500);
    });
  });
}
