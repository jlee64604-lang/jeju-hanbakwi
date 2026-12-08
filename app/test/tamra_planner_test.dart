// TAMRA 계산(lib/tamra/tamra_planner.dart)을 화면 없이 확인합니다.
// 웹 web/src/lib/tamraPlanner.test.ts 와 같은 경우를 옮겨, 웹과 앱이 같은 답을 내는지 봅니다.
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/models/dialect.dart';
import 'package:jeju_hanbakwi/models/tamra.dart';
import 'package:jeju_hanbakwi/tamra/tamra_content.dart';
import 'package:jeju_hanbakwi/tamra/tamra_planner.dart';

import 'support.dart' hide pageOf; // 테스트 보조의 pageOf(서버 쪽 묶음)와 이름이 겹쳐서 가립니다

TamraItem item(String id, String ko, {TamraLocation? location, String category = 'place', List<String> related = const []}) =>
    TamraItem.fromJson(tamraItemJson(id: id, ko: ko, category: category, location: location, related: related));

TamraSaved saved(String id, String ko, {TamraLocation? location, String category = 'place'}) =>
    TamraSaved.of(item(id, ko, location: location, category: category));

void main() {
  dialectTests();
  travelTests();
  translateTests();
  group('아카이브 쪽 넘기기(pageSlice · pageNumbers)', () {
    final list = List.generate(13, (i) => i);
    test('한 쪽에 6건씩, 마지막 쪽은 남은 만큼', () {
      expect(archivePage, 6);
      final first = pageSlice(list, 1);
      expect(first.items, list.sublist(0, 6));
      expect(first.page, 1);
      expect(first.pages, 3);
      expect(pageSlice(list, 2).items, list.sublist(6, 12));
      expect(pageSlice(list, 3).items, [12]);
    });
    test('범위 밖 쪽 · 빈 목록 · 6건 이하는 가까운 쪽으로 바로잡고 쪽 수는 1', () {
      expect(pageSlice(list, 0).page, 1);
      expect(pageSlice(list, 99).page, 3);
      expect(pageSlice(list, 99).items, [12]);
      final empty = pageSlice(<int>[], 1);
      expect(empty.items, isEmpty);
      expect(empty.pages, 1);
      expect(pageSlice(list.sublist(0, 6), 1).pages, 1);
    });
    test('번호 줄: 6쪽 이하는 모두, 많으면 1 2 3 · 지금 쪽 앞뒤 · 끝 쪽 사이를 …(null)로', () {
      expect(pageNumbers(1, 1), [1]);
      expect(pageNumbers(2, 6), [1, 2, 3, 4, 5, 6]);
      expect(pageNumbers(1, 12), [1, 2, 3, null, 12]);
      expect(pageNumbers(6, 12), [1, 2, 3, null, 5, 6, 7, null, 12]);
      expect(pageNumbers(4, 12), [1, 2, 3, 4, 5, null, 12]);
      expect(pageNumbers(12, 12), [1, 2, 3, null, 11, 12]);
    });
  });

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
    test('자유 입력은 한 줄로 다듬고 500자까지(서버 MAX_CHAT_CHARS)', () {
      expect(cleanNote('  운전   못\n해요 '), '운전 못 해요');
      expect(cleanNote(null), '');
      expect(noteMax, 500);
      expect(cleanNote('가' * 250).length, 250);
      expect(cleanNote('가' * 600).length, noteMax);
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
        {'flavor': 'citrus', 'scene': 'west', 'pace': 'deep', 'note': '2박 3일', 'lang': 'zh', 'asked': 0},
      );
      expect(oracleRequest({'flavor': 'citrus', 'scene': 'west', 'pace': 'deep'}, '혼자', TamraLang.ko, asked: 1)!['asked'], 1);
      expect(oracleRequest({'flavor': 'citrus', 'scene': 'west', 'pace': 'deep'}, '  ', TamraLang.ko)!.containsKey('asked'), isFalse);
    });

    test('신탁 주소: STEP 4 비면 규칙, 문장이 있으면 AI, 담은 항목은 기존 주소', () {
      expect(oraclePath({'note': ''}), '/tamra/oracle-rule');
      expect(oraclePath({'note': '부모님과'}), '/tamra/oracle-chat');
      expect(oraclePath({'item_ids': ['a'], 'note': '부모님과'}), '/tamra/oracle');
    });

    test('되묻기 횟수: 덧붙인 문장이면 이어 가고, 새 문장이면 0', () {
      expect(askedFor('렌트 안 했어요', '렌트 안 했어요, 친구', 1), 1);
      expect(askedFor('렌트 안 했어요', '좋은 데 추천해줘', 1), 0);
      expect(askedFor('', '혼자', 1), 0);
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

  group('AI 이용 규칙 (웹 planner.js 의 aiErrorKey · waitSeconds · quotaView 와 같음)', () {
    test('막힌 까닭: 401 로그인 · 429 횟수/분당 · 403 봇/주소, 그 밖은 null', () {
      expect(aiBlockOf(401, null), AiBlock.login);
      expect(aiBlockOf(429, 'quota_exhausted'), AiBlock.quotaOut);
      expect(aiBlockOf(429, 'rate_limited'), AiBlock.slowDown);
      expect(aiBlockOf(429, null), AiBlock.slowDown);
      expect(aiBlockOf(403, 'bot_check_failed'), AiBlock.botCheck);
      expect(aiBlockOf(403, 'bad_origin'), AiBlock.blocked);
      expect(aiBlockOf(422, null), isNull);
      expect(aiBlockOf(null, null), isNull);
    });

    test('기다릴 초: 서버의 retry_after, 없거나 0 이하면 60', () {
      expect(waitSeconds(12), 12);
      expect(waitSeconds(null), 60);
      expect(waitSeconds(0), 60);
    });

    test('버튼 옆 한 줄: 로그인 > 내 키 > 남은 횟수', () {
      const q2 = AiQuota(limit: 5, used: 3, remaining: 2);
      const q0 = AiQuota(limit: 5, used: 5, remaining: 0);
      expect(quotaView(q2, loggedIn: false, hasUserKey: true).kind, QuotaKind.login);
      expect(quotaView(q0, loggedIn: true, hasUserKey: true).kind, QuotaKind.own);
      final free = quotaView(q2, loggedIn: true, hasUserKey: false);
      expect((free.kind, free.remaining, free.limit), (QuotaKind.free, 2, 5));
      expect(quotaView(q0, loggedIn: true, hasUserKey: false).kind, QuotaKind.out);
      expect(quotaView(const AiQuota(limit: 5, used: 6, remaining: -1), loggedIn: true, hasUserKey: false).remaining, 0);
      expect(quotaView(null, loggedIn: true, hasUserKey: false).kind, QuotaKind.unknown);
    });
  });

  group('술 빚는 곳 (웹 tamraPlanner.test.ts 와 같은 경우)', () {
    TamraBrewery brewery(String id, String kind, {String course = 'seolmundae'}) =>
        TamraBrewery.fromJson(tamraBreweryJson(id: id, kind: kind, course: course));

    test('장소 이름 갈래: 전통주 · 소주 = 양조장, 와인 · 과실주 = 와이너리, 맥주 = 브루어리, 모르는 종류는 양조장', () {
      expect(['traditional', 'soju', 'wine', 'fruit', 'beer'].map(placeType), ['maker', 'maker', 'winery', 'winery', 'brewery']);
      expect(placeType('모르는 종류'), 'maker');
    });

    test('투어 · 시음 · 구매 한 칸: ok 가 true / false / null → yes / no / unknown', () {
      TamraBreweryFact fact(bool? ok) => TamraBreweryFact(ok: ok, text: '');
      expect([true, false, null].map((ok) => factState(fact(ok))), ['yes', 'no', 'unknown']);
    });

    test('하위 분류로 거른다: spirit 은 전통주 · 소주, winery 는 와인 · 과실주, brewery 는 맥주, 빈 글은 전체', () {
      final list = [brewery('t', 'traditional'), brewery('s', 'soju'), brewery('w', 'wine'), brewery('f', 'fruit'), brewery('b', 'beer')];
      List<String> ids(String group) => breweriesFor(list, group, '').map((b) => b.id).toList();
      expect(ids('spirit'), ['t', 's']);
      expect(ids('winery'), ['w', 'f']);
      expect(ids('brewery'), ['b']);
      expect(ids(''), hasLength(5));
      expect(ids('myth'), isEmpty);
    });

    test('archiveView: 양조장은 하위로 거르고(와인 · 맥주 하위는 샘플을 받지 않음), 나머지는 큰 분류 그대로', () {
      expect(archiveView('', ''), (fetchCategory: '', showMakers: true, makerGroup: ''));
      expect(archiveView('maker', ''), (fetchCategory: 'spirit', showMakers: true, makerGroup: ''));
      expect(archiveView('maker', 'spirit'), (fetchCategory: 'spirit', showMakers: true, makerGroup: 'spirit'));
      expect(archiveView('maker', 'winery'), (fetchCategory: null, showMakers: true, makerGroup: 'winery'));
      expect(archiveView('maker', 'brewery'), (fetchCategory: null, showMakers: true, makerGroup: 'brewery'));
      expect(archiveView('myth', ''), (fetchCategory: 'myth', showMakers: false, makerGroup: ''));
      expect(archiveView('food', 'winery'), (fetchCategory: 'food', showMakers: false, makerGroup: '')); // 하위는 양조장에서만
    });

    test('코스로도 거르고, 코스가 비면 모든 코스', () {
      final list = [brewery('a', 'wine', course: 'seolmundae'), brewery('b', 'beer', course: 'yeongdeung')];
      expect(breweriesFor(list, '', 'yeongdeung').map((b) => b.id), ['b']);
      expect(breweriesFor(list, 'winery', 'yeongdeung'), isEmpty);
      expect(breweriesFor(list, '', ''), hasLength(2));
    });
  });

  group('메뉴판 읽기 결과', () {
    List<TamraMenuLine> lines() => TamraMenuResult.fromJson(tamraMenuScanJson()).items;

    test('결과별 개수', () {
      expect(scanCounts(lines()), (matched: 1, confirm: 1, unknown: 1));
      expect(scanCounts(const []), (matched: 0, confirm: 0, unknown: 0));
    });

    test('후보를 고르면 그 줄만 성공으로, 없는 후보 · 범위 밖은 그대로', () {
      final before = lines();
      final after = chooseCandidate(before, 1, 'jeonbok-gui');
      expect(after[1].status, 'matched');
      expect(after[1].menu!.id, 'jeonbok-gui');
      expect(after[1].candidates, isEmpty);
      expect(after[0].status, 'matched');
      expect(before[1].status, 'confirm'); // 원래 목록은 그대로
      expect(chooseCandidate(before, 1, 'nope'), same(before));
      expect(chooseCandidate(before, 9, 'jeonbok-gui'), same(before));
    });

    test('"아니에요"는 그 줄을 실패로', () {
      final after = rejectCandidates(lines(), 1);
      expect(after[1].status, 'unknown');
      expect(after[1].menu, isNull);
      expect(after[1].original, '전복밥');
      expect(scanCounts(after), (matched: 1, confirm: 0, unknown: 2));
    });

    test('사진 종류는 앞부분 내용으로: jpeg · png · webp, 그 밖은 null', () {
      expect(mediaTypeOf([0xFF, 0xD8, 0xFF, 0xE0]), 'image/jpeg');
      expect(mediaTypeOf([0x89, 0x50, 0x4E, 0x47, 0x0D]), 'image/png');
      expect(mediaTypeOf([0x52, 0x49, 0x46, 0x46, 0, 0, 0, 0, 0x57, 0x45, 0x42, 0x50]), 'image/webp');
      expect(mediaTypeOf([0x52, 0x49, 0x46, 0x46, 0, 0, 0, 0, 0x41, 0x56, 0x49, 0x20]), isNull); // RIFF 지만 WEBP 아님
      expect(mediaTypeOf([1, 2]), isNull);
      expect(mediaTypeOf(const []), isNull);
    });

    test('오류 갈래: 422 다시 찍기 · 413 너무 큼 · 503 서버 키 없음 · 502 AI 실패 · 그 밖은 연결 안 됨', () {
      expect(scanErrorOf(422), ScanError.retake);
      expect(scanErrorOf(413), ScanError.tooLarge);
      expect(scanErrorOf(503), ScanError.notReady);
      expect(scanErrorOf(502), ScanError.aiDown);
      expect(scanErrorOf(null), ScanError.offline);
      expect(scanErrorOf(500), ScanError.offline);
    });
  });
}

// ── 제주어 사전: 분류 묶음 · 거르기 ──
List<DialectEntry> _dialectItems() => DialectList.fromJson(dialectJson()).items;

void dialectTests() {
  group('제주어 사전', () {
    test('분류 이름의 첫 마디로 묶는다', () {
      expect(dialectGroup('바다·해녀'), '바다');
      expect(dialectGroup('방언 · 인사말'), '방언');
      expect(dialectGroup('자연'), '자연');
    });

    test('묶음은 처음 나온 순서대로 한 번씩만', () {
      expect(dialectGroups(_dialectItems()), ['주거', '바다', '음식']);
    });

    test('묶음 · 검색어로 거르고, 비우면 전체', () {
      final items = _dialectItems();
      expect(filterDialect(items, '', '').length, 4);
      expect(filterDialect(items, '바다', '').map((i) => i.word), ['숨비소리', '테왁']);
      expect(filterDialect(items, '', '고구마').map((i) => i.word), ['감저']); // 뜻으로 찾기
      expect(filterDialect(items, '', ' 숨비질 ').map((i) => i.word), ['숨비소리']); // 다른 표기 · 앞뒤 공백
      expect(filterDialect(items, '', 'SWEET').map((i) => i.word), ['감저']); // 영어 · 대소문자 무시
      expect(filterDialect(items, '음식', '올레'), isEmpty);
    });
  });
}

void travelTests() {
  group('여행 제주어', () {
    final items = TravelList.fromJson(travelJson()).items;
    test('분류는 처음 나온 순서대로 한 번씩만', () {
      expect(travelCategories(items), ['인사', '식당·음식']);
    });
    test('분류를 고르면 그것만, 비우면 전체', () {
      expect(filterTravel(items, '인사').map((i) => i.jeju), ['혼저 옵서', '안녕 하우꽈?']);
      expect(filterTravel(items, '').length, 3);
      expect(filterTravel(items, '없는분류'), isEmpty);
    });
  });
}

void translateTests() {
  test('번역 오류 갈래: 상태 번호로 나눈다', () {
    expect(translateErrorOf(422), TranslateError.bad);
    expect(translateErrorOf(503), TranslateError.notReady);
    expect(translateErrorOf(502), TranslateError.aiDown);
    expect(translateErrorOf(null), TranslateError.offline);
    expect(translateErrorOf(500), TranslateError.offline);
    expect(listenErrorOf(422), ListenError.noVoice);
    expect(listenErrorOf(413), ListenError.tooLong);
    expect(listenErrorOf(503), ListenError.notReady);
    expect(listenErrorOf(502), ListenError.aiDown);
    expect(listenErrorOf(null), ListenError.offline);
    expect(translateMaxChars, 500);
  });

  group('하루 코스 (웹 planner.js 의 todayKey · courseAvailable · toursOnDay 와 같은 경우)', () {
    test('DateTime 을 월요일 시작 요일 키로 바꾼다 (일요일 = sun)', () {
      expect(todayKey(DateTime(2026, 12, 7)), 'mon'); // 2026-12-07 월요일
      expect(todayKey(DateTime(2026, 12, 13)), 'sun');
    });
    test('open_days 가 있는 양조장만 코스를 짤 수 있고, 투어는 그 요일 것만 고른다', () {
      final magpie = TamraBrewery.fromJson(tamraBrewerySamples().last);
      expect(courseAvailable(magpie), isTrue);
      expect(courseAvailable(TamraBrewery.fromJson(tamraBreweryJson())), isFalse);
      expect(toursOnDay(magpie, 'wed').map((t) => t.id), ['magpie-weekday', 'magpie-class']);
      expect(toursOnDay(magpie, 'mon').map((t) => t.id), ['magpie-weekday']);
      expect(toursOnDay(magpie, 'sat'), isEmpty); // 평일 투어는 토요일에 없음
    });
  });

  group('근처 더 보기 (웹 planner.js 의 autoNearRows 와 같은 경우)', () {
    TamraBrewery brewery(List<Map<String, dynamic>> auto) => TamraBrewery.fromJson(tamraBreweryJson(nearbyAuto: auto));
    Map<String, dynamic> near(int id, String name, num km, {bool approx = false}) =>
        {'spot_id': id, 'name': name, 'category': '관광지', 'address': '', 'distance_km': km, 'approx': approx};

    test('올바른 줄만 가까운 순으로, 대략 좌표 표시는 그대로', () {
      final rows = autoNearRows(brewery([near(2, '먼 곳', 6.6, approx: true), near(1, '가까운 곳', 1.1), near(3, '', 2), near(4, '음수', -1)]));
      expect(rows.map((r) => r.name), ['가까운 곳', '먼 곳']);
      expect(rows[0].approx, isFalse);
      expect(rows[1].approx, isTrue);
      expect(rows[0].distanceKm, 1.1);
    });

    test('서버가 칸을 주지 않으면 빈 목록(옛 응답에도 죽지 않음)', () {
      final json = tamraBreweryJson()..remove('nearby_auto');
      expect(autoNearRows(TamraBrewery.fromJson(json)), isEmpty);
      expect(autoNearRows(brewery([])), isEmpty);
    });

    test('거리 숫자: 정수는 소수점 없이, 아니면 그대로', () {
      expect(kmNumber(7.0), '7');
      expect(kmNumber(5.8), '5.8');
    });
  });

  group('투어 · 체험 카드 (웹 planner.js 의 tourRows · tourBookingUrl · tourMailto 와 같은 경우)', () {
    TamraBreweryTour tour(Map<String, dynamic> over) => TamraBreweryTour.fromJson({
          'id': 't', 'name': '투어', 'kind': 'guided', 'source': 'https://a.b', 'checked': '2026-12-07', ...over,
        });
    final brewery = TamraBrewery.fromJson(tamraBreweryJson(id: 'magpie', name: '맥파이 브루어리', kind: 'beer'));

    test('요금 · 시간은 늘 보이고(없으면 null), 나머지는 값이 있을 때만', () {
      final rows = tourRows(tour({'group': '2인 이상'}));
      expect(rows.map((r) => r.key), ['price', 'schedule', 'group']);
      expect(rows.first.value, isNull);
      expect(rows.last.value, '2인 이상');
      expect(tourRows(tour({'price': '1인 20,000원', 'schedule': '토 13:00'})).every((r) => r.value != null), isTrue);
    });

    test('예약 주소는 https 만 연결한다', () {
      expect(tourBookingUrl(tour({'booking_url': 'https://naver.me/IDFUT0oh'})).toString(), 'https://naver.me/IDFUT0oh');
      expect(tourBookingUrl(tour({'booking_url': 'http://a.b'})), isNull);
      expect(tourBookingUrl(tour({'booking_url': 'javascript:alert(1)'})), isNull);
      expect(tourBookingUrl(tour({})), isNull);
    });

    test('영어 투어 문의 메일: 문의 주소가 있을 때만, 제목에 [Tour] 또는 [Tasting Class]', () {
      final mail = tourMailto(tour({'inquiry_email': 'info@magpiebrewing.com'}), brewery)!;
      expect(mail.scheme, 'mailto');
      expect(mail.path, 'info@magpiebrewing.com');
      expect(mail.queryParameters['subject'], '[Tour] English tour request - 맥파이 브루어리');
      expect(mail.queryParameters['body'], contains('Number of people:'));
      final cls = tourMailto(tour({'kind': 'class', 'inquiry_email': 'info@magpiebrewing.com'}), brewery)!;
      expect(cls.queryParameters['subject'], startsWith('[Tasting Class]'));
      expect(tourMailto(tour({}), brewery), isNull);
    });

    test('투어 칸이 없는 옛 서버 글도 읽고 빈 목록이 된다', () {
      final json = tamraBreweryJson()..remove('tours');
      expect(TamraBrewery.fromJson(json).tours, isEmpty);
    });
  });
}
