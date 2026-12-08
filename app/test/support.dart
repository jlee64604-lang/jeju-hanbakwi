import 'dart:async';
import 'dart:typed_data';

import 'package:jeju_hanbakwi/api/api_client.dart';
import 'package:jeju_hanbakwi/audio/voice_recorder.dart';
import 'package:jeju_hanbakwi/auth/auth_service.dart';
import 'package:jeju_hanbakwi/auth/consent.dart';
import 'package:jeju_hanbakwi/models/dialect.dart';
import 'package:jeju_hanbakwi/models/itinerary.dart';
import 'package:jeju_hanbakwi/models/spot.dart';
import 'package:jeju_hanbakwi/models/tamra.dart';
import 'package:jeju_hanbakwi/models/tamra_board.dart';
import 'package:jeju_hanbakwi/models/topic.dart';
import 'package:jeju_hanbakwi/models/trip.dart';
import 'package:jeju_hanbakwi/models/weather.dart';

import 'topics_support.dart';

export 'topics_support.dart';

/// 테스트에서 쓰는 관광지 JSON (docs/api.md 의 Spot 모양).
Map<String, dynamic> spotJson({int id = 1, String title = '성산일출봉', bool indoor = false, String? imageUrl}) => {
  'id': id,
  'title': title,
  'category': '관광지',
  'area': '동부',
  'address': '제주특별자치도 서귀포시 성산읍 일출로 284-12',
  'lat': 33.4581,
  'lng': 126.9426,
  'image_url': imageUrl,
  'overview': '긴 소개 글',
  'one_liner': '한 줄 소개',
  'theme_tags': ['오름', '바다'],
  'indoor': indoor,
};

Map<String, dynamic> weatherJson({bool rainy = true}) => {
  'rainy_today': rainy,
  'message': '오늘 제주는 비 소식이 있어요. 실내 코스를 추천해요.',
  'areas': [
    {
      'area': '제주시',
      'days': [
        {'date': '2026-12-01', 'label': '비', 'icon': 'rain', 'temp_min': 8.1, 'temp_max': 12.4, 'rain_prob': 80},
      ],
    },
  ],
};

/// 서버 없이 화면을 시험하기 위한 가짜 ApiClient. 어떤 조건으로 불렸는지 기록합니다.
class FakeApi extends ApiClient {
  FakeApi({this.spots = const [], this.total, this.rainy = true, this.failSpots = false, this.tamraItems, this.failTamra = false, this.tamraBreweries = const []})
    : super(baseUrl: 'http://fake');

  /// TAMRA 아카이브가 받을 항목(json). null 이면 [tamraSampleJson] 세 건.
  final List<Map<String, dynamic>>? tamraItems;
  bool failTamra;
  final List<Map<String, String?>> tamraCalls = [];

  /// 술 빚는 곳(json). 기본은 비어 있어서 기존 아카이브 테스트는 그대로입니다. failBreweries 면 서버가 꺼진 것처럼 실패합니다.
  final List<Map<String, dynamic>> tamraBreweries;
  bool failBreweries = false;
  int breweryCalls = 0;

  /// 제주어 사전(json). failDialect 면 서버가 꺼진 것처럼 실패합니다.
  bool failDialect = false;
  int dialectCalls = 0;

  /// 제주어 글자 번역. translateError 가 있으면 그 오류로 실패, translateGate 가 있으면 끝날 때까지 답을 미룸.
  final List<String> translateCalls = [];
  ApiException? translateError;
  Completer<void>? translateGate;
  Map<String, dynamic>? translateResult;

  @override
  Future<DialectTranslation> postTamraDialectTranslate(String text) async {
    translateCalls.add(text);
    await translateGate?.future;
    if (translateError != null) throw translateError!;
    return DialectTranslation.fromJson(translateResult ?? translateJson(text));
  }

  /// 제주어 음성 번역(말하기). listenError 가 있으면 그 오류로 실패합니다.
  final List<Uint8List> listenCalls = [];
  ApiException? listenError;
  Completer<void>? listenGate;
  String heardText = '혼저 옵서예. 올레 앞이우다.';

  @override
  Future<DialectTranslation> postTamraDialectListen(Uint8List wav) async {
    listenCalls.add(wav);
    await listenGate?.future;
    if (listenError != null) throw listenError!;
    return DialectTranslation.fromJson({...translateJson(heardText), 'heard': heardText});
  }

  /// TAMRA 지도(장소 · 다녀온 곳). failBoard 면 장소를 못 받고, visitError 가 있으면 저장 · 목록이 그 오류로 실패합니다.
  bool failBoard = false;
  int boardCalls = 0;
  Set<String> visits = {};
  ApiException? visitError;
  final List<String> visitCalls = []; // 'PUT id' · 'DELETE id'

  @override
  Future<BoardList> getTamraBoard() async {
    boardCalls++;
    if (failBoard) throw const ApiException('서버에 연결할 수 없어요. 잠시 후 다시 시도해 주세요.');
    return BoardList.fromJson(boardJson());
  }

  @override
  Future<Set<String>> getMyTamraVisits() async {
    if (visitError != null) throw visitError!;
    return {...visits};
  }

  @override
  Future<void> markTamraVisit(String placeId) async {
    visitCalls.add('PUT $placeId');
    if (visitError != null) throw visitError!;
    visits.add(placeId);
  }

  @override
  Future<void> unmarkTamraVisit(String placeId) async {
    visitCalls.add('DELETE $placeId');
    if (visitError != null) throw visitError!;
    visits.remove(placeId);
  }

  bool failTravel = false;
  int travelCalls = 0;

  @override
  Future<TravelList> getTamraDialectTravel() async {
    travelCalls++;
    if (failTravel) throw const ApiException('서버에 연결할 수 없어요. 잠시 후 다시 시도해 주세요.');
    return TravelList.fromJson(travelJson());
  }

  @override
  Future<DialectList> getTamraDialect() async {
    dialectCalls++;
    if (failDialect) throw const ApiException('서버에 연결할 수 없어요. 잠시 후 다시 시도해 주세요.');
    return DialectList.fromJson(dialectJson());
  }

  @override
  Future<TamraBreweryList> getTamraBreweries() async {
    breweryCalls++;
    if (failBreweries) throw const ApiException('서버에 연결할 수 없어요. 잠시 후 다시 시도해 주세요.');
    return TamraBreweryList.fromJson({'checked': '2026-12-04', 'notice': '확인한 내용입니다.', 'breweries': tamraBreweries});
  }

  /// 하루 코스(GET /tamra/breweries/{id}/course)의 가짜 답. 부른 값은 courseCalls 에 쌓입니다.
  final courseCalls = <Map<String, String?>>[];
  @override
  Future<TamraDayCourse> getTamraBreweryCourse(String id, {required String day, String? tour, String? at}) async {
    courseCalls.add({'id': id, 'day': day, 'tour': tour, 'at': at});
    return TamraDayCourse.fromJson({
      'steps': [
        {'kind': 'spot', 'start': '16:33', 'end': '17:33', 'name': '불탑사 · 원당사지', 'note': '무료', 'travel_min': 17},
        {'kind': 'tour', 'start': '18:00', 'end': '18:40', 'name': '양조장 투어 (평일)', 'note': '', 'travel_min': null},
      ],
      'omitted': [{'name': '금뽕똘', 'reason': '운영 시간에 맞지 않음'}],
    });
  }

  @override
  Future<TamraList> getTamraItems({String? category, String? course, String? weather}) async {
    tamraCalls.add({'category': category, 'course': course, 'weather': weather});
    if (failTamra) throw const ApiException('서버에 연결할 수 없어요. 잠시 후 다시 시도해 주세요.');
    // 서버처럼 조건에 맞는 것만 돌려줍니다(빈 값은 거르지 않음).
    final all = tamraItems ?? tamraSampleJson();
    final items = [
      for (final j in all)
        if ((category == null || category.isEmpty || j['category'] == category) &&
            (course == null || course.isEmpty || j['course'] == course) &&
            (weather == null || weather.isEmpty || (j['weather'] as List).contains(weather)))
          TamraItem.fromJson(j),
    ];
    return TamraList(notice: '학습용 샘플입니다.', total: items.length, items: items);
  }

  /// AI 신탁 플래너에 보낸 요청 본문들. failOracle 이면 서버가 꺼진 것처럼 실패합니다.
  final List<Map<String, dynamic>> oracleCalls = [];
  bool failOracle = false;

  /// 신탁 요청을 AI 규칙으로 막고 싶을 때(예: 429 quota_exhausted). null 이면 막지 않습니다.
  ApiException? oracleBlock;
  Completer<void>? oracleGate; // 있으면 이것이 끝날 때까지 답을 미룸(받는 중 화면을 보려고)

  /// STEP 4 답(type · message · quick_replies 등)을 차례로 덧씌웁니다. 비면 규칙 신탁 모양 그대로.
  final List<Map<String, dynamic>> oracleExtras = [];

  /// GET /tamra/ai-quota 가 돌려줄 남은 횟수. null 이면 서버가 꺼진 것처럼 실패합니다.
  AiQuota? aiQuota = const AiQuota(limit: 5, used: 0, remaining: 5);
  int quotaCalls = 0;

  @override
  Future<AiQuota> getAiQuota() async {
    quotaCalls++;
    if (aiQuota == null) throw const ApiException('서버에 연결할 수 없어요. 잠시 후 다시 시도해 주세요.');
    return aiQuota!;
  }

  @override
  Future<TamraOracle> postTamraOracle(Map<String, dynamic> body) async {
    oracleCalls.add(body);
    await oracleGate?.future;
    if (failOracle) throw const ApiException('서버에 연결할 수 없어요. 잠시 후 다시 시도해 주세요.');
    if (oracleBlock != null) throw oracleBlock!;
    final extra = oracleExtras.isEmpty ? const <String, dynamic>{} : oracleExtras.removeAt(0);
    return TamraOracle.fromJson({...tamraOracleJson(ids: (body['item_ids'] as List?)?.cast<String>()), ...extra});
  }

  // 메뉴판 사진 읽기
  final List<String> menuScanCalls = [];
  final List<String> menuScanTypes = [];
  ApiException? menuScanError;
  Completer<void>? menuScanGate; // 있으면 이것이 끝날 때까지 답을 미룸(읽는 중 화면을 보려고)
  Map<String, dynamic>? menuScanResult;

  @override
  Future<TamraMenuResult> postTamraMenuDecode(String imageBase64, {String mediaType = 'image/jpeg'}) async {
    menuScanCalls.add(imageBase64);
    menuScanTypes.add(mediaType);
    await menuScanGate?.future;
    if (menuScanError != null) throw menuScanError!;
    return TamraMenuResult.fromJson(menuScanResult ?? tamraMenuScanJson());
  }

  final List<Spot> spots;
  final int? total;
  final bool rainy;
  bool failSpots;

  final List<Map<String, Object?>> spotCalls = [];

  @override
  Future<Meta> getMeta() async => const Meta(themes: ['바다', '오름'], areas: ['제주시', '동부'], categories: ['관광지']);

  @override
  Future<Weather> getWeather() async => Weather.fromJson(weatherJson(rainy: rainy));

  // 기업 주제: 화면 테스트가 서버 없이 돌도록 샘플 응답을 줍니다.
  @override
  Future<List<Topic>> getTopics() async => [for (final j in topicsJson()) Topic.fromJson(j)];

  @override
  Future<CoastTour> getCoastTour() async => CoastTour.fromJson(coastJson());

  @override
  Future<GlobalGuide> getGlobalGuide({String lang = 'en'}) async => GlobalGuide.fromJson(globalJson(lang: lang));

  @override
  Future<LocalGuide> getLocalGuide({int? month}) async => LocalGuide.fromJson(localJson(month: month ?? 11));

  @override
  Future<SpotPage> getSpots({
    String? q,
    String? theme,
    String? area,
    String? category,
    bool? indoor,
    int? cursor,
    int size = 20,
  }) async {
    spotCalls.add({'q': q, 'theme': theme, 'area': area, 'indoor': indoor, 'cursor': cursor, 'size': size});
    if (failSpots) throw const ApiException('서버에 연결할 수 없어요. 잠시 후 다시 시도해 주세요.');
    // 진짜 서버처럼: total 은 첫 묶음(cursor 없음)에서만, 아직 남았으면 next_cursor 를 줍니다.
    final all = total ?? spots.length;
    final received = (cursor ?? 0) + spots.length;
    return SpotPage(
      items: spots,
      nextCursor: received < all ? received : null,
      total: cursor == null ? all : null,
      size: size,
    );
  }
}

/// 응답 시점을 테스트가 정하는 API. gated 를 켜면 getSpots 가 Completer 가 풀릴 때까지 기다립니다.
class GatedApi extends FakeApi {
  GatedApi({super.spots, super.total});
  bool gated = false;
  final pending = <({String? theme, int? cursor, Completer<SpotPage> done})>[];

  @override
  Future<SpotPage> getSpots({
    String? q,
    String? theme,
    String? area,
    String? category,
    bool? indoor,
    int? cursor,
    int size = 20,
  }) {
    if (!gated) {
      return super.getSpots(q: q, theme: theme, area: area, category: category, indoor: indoor, cursor: cursor, size: size);
    }
    final done = Completer<SpotPage>();
    pending.add((theme: theme, cursor: cursor, done: done));
    return done.future;
  }
}

/// 테스트용 묶음. 첫 묶음(기본)은 total 이 숫자, 이어지는 묶음은 total 을 null 로 줍니다.
SpotPage pageOf(List<String> titles, {int? total = 2, int? nextCursor, int startId = 100}) => SpotPage(
  items: [for (var i = 0; i < titles.length; i++) Spot.fromJson(spotJson(id: startId + i, title: titles[i]))],
  nextCursor: nextCursor,
  total: total,
  size: 20,
);

const planDay = ItineraryDay(
  day: 1,
  date: null,
  weather: null,
  items: [ItineraryItem(time: '오전', spotId: 1, title: '성산일출봉', reason: '일출')],
);

/// 일정 짜기·저장만 흉내 내는 가짜 서버. 불린 내용을 기록합니다.
class PlanApi extends FakeApi {
  bool failPlan = false;
  bool failSave = false;

  /// true 면 서버가 일정을 자동으로 저장해 준 것처럼 답합니다(로그인한 채로 짠 경우).
  bool autoSaved = false;
  final planCalls = <Map<String, Object?>>[];
  final saveCalls = <String>[];

  @override
  Future<PlanResult> plan({required String message, int days = 2, String? companions, String? startDate}) async {
    planCalls.add({'message': message, 'days': days, 'companions': companions, 'startDate': startDate});
    if (failPlan) throw const ApiException('지금은 이 기능을 쓸 수 없어요.', statusCode: 503);
    return PlanResult(
      mode: 'ai',
      answer: '추천이에요',
      itinerary: const [planDay],
      sources: const [],
      savedTrip: autoSaved ? (id: 7, title: message) : null,
    );
  }

  @override
  Future<Trip> saveTrip({required String title, required List<ItineraryDay> itinerary}) async {
    saveCalls.add(title);
    if (failSave) throw const ApiException('로그인이 필요해요.', statusCode: 401);
    return Trip(id: 1, title: title, itinerary: itinerary, createdAt: '');
  }
}

/// 테스트에서 쓰는 TAMRA 항목 JSON (docs/api.md 의 TamraItem 모양).
Map<String, dynamic> tamraItemJson({
  String id = 'food-momguk',
  String ko = '몸국',
  String category = 'food',
  String course = 'yeongdeung',
  TamraLocation? location,
  List<String> weather = const [],
  List<String> guide = const [],
  List<String> related = const [],
}) => {
  'id': id,
  'category': category,
  'course': course,
  'name': {'ko': ko, 'en': ko, 'zh': ko},
  'summary': {'ko': '$ko 설명', 'en': '$ko summary', 'zh': '$ko 說明'},
  'location': location?.toJson(),
  'image': null,
  'source': {'type': 'sample', 'name': '샘플'},
  'weather': weather,
  'guide': guide,
  'related': related,
};

/// 아카이브 화면 테스트용 세 건: 음식(함께 보기 → 술) · 술 · 장소.
List<Map<String, dynamic>> tamraSampleJson() => [
  tamraItemJson(id: 'food-momguk', ko: '몸국', category: 'food', course: 'seolmundae', weather: ['rain'], guide: ['corkage'], related: ['spirit-omegi']),
  tamraItemJson(id: 'spirit-omegi', ko: '오메기술', category: 'spirit', course: 'seolmundae', weather: ['rain'], guide: ['transit']),
  tamraItemJson(id: 'place-gimnyeong', ko: '김녕 해안', category: 'place', course: 'yeongdeung', location: const TamraLocation(33.55, 126.75), weather: ['wind', 'clear']),
];

/// 술 빚는 곳 한 곳(서버 TamraBrewery 모양).
/// 제주어 사전 응답 — 분류 세 가지(주거 · 바다 · 음식)에 네 낱말.
Map<String, dynamic> dialectJson() => {
      'notice': '학습용 데이터입니다.',
      'checked': '2026-12-04',
      'total': 4,
      'items': [
        {'id': 'olle', 'word': '올레', 'category': '주거·생활', 'standard': '골목길', 'explain': '큰길에서 집 대문까지 이어지는 좁은 골목입니다.', 'en': 'Olle: a narrow lane to the gate.', 'also': <String>[], 'sources': [{'name': '제주도청 올레', 'url': 'https://example.com/olle'}]},
        {'id': 'sumbi', 'word': '숨비소리', 'category': '바다·해녀', 'standard': '해녀의 숨 내쉬는 소리', 'explain': '물 위로 올라온 해녀가 참았던 숨을 내쉬는 소리입니다.', 'en': 'Sumbi-sori: a diver’s breath.', 'also': ['숨비질'], 'sources': [{'name': '대백과 숨비소리', 'url': 'https://example.com/sumbi'}]},
        {'id': 'tewak', 'word': '테왁', 'category': '바다·해녀', 'standard': '해녀의 부표', 'explain': '해녀가 바다에서 붙잡는 둥근 부표입니다.', 'en': 'Tewak: a float.', 'also': <String>[], 'sources': [{'name': '대백과 테왁', 'url': 'https://example.com/tewak'}]},
        {'id': 'gamjeo', 'word': '감저', 'category': '음식·농사', 'standard': '고구마', 'explain': '제주에서 고구마를 부르는 말입니다.', 'en': 'Gamjeo: sweet potato.', 'also': <String>[], 'sources': [{'name': '제주어사전 감저', 'url': 'https://example.com/gamjeo'}]},
      ],
    };

/// 여행 제주어 응답 — 분류 두 가지(인사 · 식당·음식)에 세 항목.
Map<String, dynamic> travelJson() => {
      'notice': '여행 중 써 보기 좋은 제주어입니다.',
      'checked': '2026-12-04',
      'total': 3,
      'items': [
        {'id': 'honjeo', 'kind': 'sentence', 'category': '인사', 'jeju': '혼저 옵서', 'standard': '어서 오십시오', 'situation': '가게에서 맞이받을 때 듣는 환영 인사.', 'en': 'Welcome!', 'zh': '歡迎光臨', 'sources': [{'name': '제주도청 생활제주어', 'url': 'https://example.com/honjeo'}]},
        {'id': 'annyeong', 'kind': 'sentence', 'category': '인사', 'jeju': '안녕 하우꽈?', 'standard': '안녕하십니까?', 'situation': '처음 만난 어르신께 건네는 기본 인사.', 'en': 'Hello, how are you?', 'zh': '您好', 'sources': [{'name': '제주도청 사투리 인사들', 'url': 'https://example.com/annyeong'}]},
        {'id': 'dokssagi', 'kind': 'sentence', 'category': '식당·음식', 'jeju': '솔문 독새기 호나 줍서', 'standard': '삶은 달걀 하나 주십시오', 'situation': '식당에서 주문할 때.', 'en': 'One boiled egg, please.', 'zh': '請給我一顆水煮蛋', 'sources': [{'name': '제주도청 목록 2쪽', 'url': 'https://example.com/egg'}]},
      ],
    };

/// 글자 번역 응답 — 사전 낱말(올레)이 나온 것으로.
Map<String, dynamic> translateJson(String text) => {
      'mode': 'ai',
      'ai_estimate': true,
      'original': text,
      'standard': '어서 오세요. 올레 앞입니다.',
      'en': 'Welcome. This is the olle.',
      'zh': '歡迎光臨。這裡是巷口。',
      'jeju': '혼저 옵서예. 올레 앞이우다.',
      'matched': ['olle', 'nope'],
    };

Map<String, dynamic> tamraBreweryJson({
  String id = 'saemju',
  String name = '제주샘주',
  String kind = 'traditional',
  String course = 'jacheongbi',
  String status = 'open',
  bool? tasting = true,
  List<Map<String, dynamic>> tours = const [],
  List<Map<String, dynamic>> nearbyAuto = const [],
  List<String> openDays = const [],
}) => {
  'id': id,
  'name': name,
  'kind': kind,
  'area': '제주시 애월읍',
  'address': '제주특별자치도 제주시 애월읍 애원로 283',
  'tel': '064-799-4225',
  'status': status,
  'course': course,
  'highlight': {'name': '고소리술', 'note': '제주 좁쌀로 빚는 증류주'},
  'summary': '$name 소개',
  'tour': {'ok': true, 'text': '체험 가능', 'source': 'https://example.com'},
  'tasting': {'ok': tasting, 'text': '시음', 'source': null},
  'buy': {'ok': null, 'text': '확인 못 함', 'source': null},
  'hours': '09:30~18:00',
  'nearby_spots': [],
  'nearby_food': [],
  'sources': [],
  'tours': tours,
  'nearby_auto': nearbyAuto,
  'open_days': openDays,
};

/// 아카이브 화면 테스트용 세 곳: 전통주 · 와인(자청비 코스 밖) · 맥주.
List<Map<String, dynamic>> tamraBrewerySamples() => [
  tamraBreweryJson(),
  tamraBreweryJson(id: 'wine1950', name: '1950 제주양조장', kind: 'wine', course: 'yeongdeung', tasting: null),
  tamraBreweryJson(id: 'magpie', name: '맥파이 브루어리', kind: 'beer', course: 'yeongdeung', openDays: ['wed', 'thu', 'fri', 'sat', 'sun'], tours: [
    tamraTourJson(),
    tamraTourJson(id: 'magpie-class', name: '비어테이스팅 클래스', kind: 'class', price: null, schedule: null, days: ['wed', 'thu', 'fri'], starts: []),
  ], nearbyAuto: [
    {'spot_id': 12, 'name': '함덕해수욕장', 'category': '관광지', 'address': '제주시 조천읍', 'distance_km': 6.6, 'approx': false},
    {'spot_id': 11, 'name': '제주4·3평화공원', 'category': '문화시설', 'address': '제주시 봉개동', 'distance_km': 5.8, 'approx': true},
  ]),
];

/// 투어 한 가지의 가짜 서버 글(맥파이 평일 투어 모양). 값을 null 로 주면 "확인 못 한 칸".
Map<String, dynamic> tamraTourJson({
  String id = 'magpie-weekday',
  String name = '양조장 투어 (평일)',
  String kind = 'guided',
  String? price = '1인 20,000원',
  String? schedule = '평일 18:00',
  List<String> days = const ['mon', 'tue', 'wed', 'thu', 'fri'],
  List<String> starts = const ['18:00'],
}) => {
  'id': id,
  'name': name,
  'kind': kind,
  'price': price,
  'schedule': schedule,
  'duration': null,
  'group': null,
  'age': '만 19세 이상 시음',
  'language': null,
  'booking_label': '네이버 예약',
  'booking_url': 'https://naver.me/IDFUT0oh',
  'inquiry_email': 'info@magpiebrewing.com',
  'note': '감귤창고를 고친 양조장',
  'source': 'https://www.magpiebrewing.com/tours',
  'checked': '2026-12-07',
  'days': days,
  'starts': starts,
};

/// POST /tamra/oracle 의 가짜 답(규칙 방식 모양). [ids] 가 있으면 그 항목만(신화 · 없는 id 는 skipped),
/// 없으면 샘플 세 건으로 하루를 짭니다. 전통주가 있으면 시음 날이고 논알코올 대안이 붙습니다.
Map<String, dynamic> tamraOracleJson({List<String>? ids}) {
  final all = {for (final j in tamraSampleJson()) j['id'] as String: j};
  final wanted = ids ?? all.keys.toList();
  final used = [for (final id in wanted) if (all[id] != null && all[id]!['category'] != 'myth') all[id]!];
  const times = ['11:00', '12:30', '14:30', '16:00'];
  return {
    'mode': 'rule',
    'course': 'seolmundae',
    'oracle': '설문대할망이 당신을 한라의 품으로 이끕니다…',
    'days': [
      {
        'day': 1,
        'tasting': used.any((j) => j['category'] == 'spirit'),
        'slots': [
          for (var i = 0; i < used.length; i++)
            {
              'time': times[i],
              'kind': used[i]['category'] == 'place' ? 'light' : 'core',
              'item_id': used[i]['id'],
              'title': (used[i]['name'] as Map)['ko'],
              'reason': '고른 이유 ${i + 1}',
            },
        ],
      },
    ],
    'sober': [
      for (final j in used)
        if (j['category'] == 'spirit') {'item_id': j['id'], 'text': '보리 미숫가루 · 오미자차'},
    ],
    'items': used,
    'skipped': [for (final id in wanted) if (!used.any((j) => j['id'] == id)) id],
  };
}

/// 로그인 상태를 손으로 바꾸는 가짜 로그인(Supabase 없이). 로그인 단추를 누르면 바로 로그인됩니다.
class LoginAuth extends AuthService {
  LoginAuth({bool loggedIn = false})
      : _in = loggedIn,
        super(configured: true, consentStore: MemoryConsentStore());

  bool _in;
  int signInCalls = 0;
  int signOutCalls = 0;

  @override
  bool get loggedIn => _in;

  @override
  String? get accessToken => _in ? 'test-token' : null;

  @override
  String? get email => _in ? 'minji@example.com' : null;

  set loggedInNow(bool value) {
    _in = value;
    notifyListeners();
  }

  @override
  Future<void> signInWithGoogle() async {
    signInCalls++;
    loggedInNow = true;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    loggedInNow = false;
  }
}

Map<String, dynamic> _menuEntryJson(String id, String ko) => {
  'id': id,
  'group': 'jeju',
  'name': {'ko': ko, 'en': '$ko-en', 'zh': '$ko-zh'},
  'summary': {'ko': '$ko 소개', 'en': '', 'zh': ''},
  'tamra_id': null,
};

/// POST /tamra/menu-decode 의 가짜 답: 성공 1 · 확인 필요 1 · 실패 1.
Map<String, dynamic> tamraMenuScanJson() => {
  'mode': 'ai',
  'kind': 'menu',
  'items': [
    {'original': '궤기국수', 'price': '9,000원', 'status': 'matched', 'score': 1.0, 'menu': _menuEntryJson('gogi-guksu', '고기국수'), 'candidates': []},
    {
      'original': '전복밥',
      'price': '15,000원',
      'status': 'confirm',
      'score': 0.67,
      'menu': null,
      'candidates': [_menuEntryJson('jeonbok-juk', '전복죽'), _menuEntryJson('jeonbok-gui', '전복구이')],
    },
    {'original': '한라산 짜장면', 'price': null, 'status': 'unknown', 'score': 0.2, 'menu': null, 'candidates': []},
  ],
};

/// 로그인 설정이 없는 앱(수업 초반)의 가짜.
class FakeAuthOff extends AuthService {
  FakeAuthOff() : super.disabled();
}


/// 마이크 없이 말하기를 시험하는 가짜 녹음기.
class FakeRecorder implements VoiceRecorder {
  FakeRecorder({this.allowed = true, this.wav});
  final bool allowed; // false 면 마이크 권한이 없는 것처럼 굽니다.
  final Uint8List? wav; // stop() 이 돌려줄 소리(기본: 아주 짧은 가짜 바이트)
  bool recording = false;
  int starts = 0;
  int cancels = 0;
  bool disposed = false;

  @override
  bool get supported => true;

  @override
  Future<bool> start() async {
    starts++;
    if (!allowed) return false;
    recording = true;
    return true;
  }

  @override
  Future<Uint8List?> stop() async {
    recording = false;
    return wav ?? Uint8List.fromList([1, 2, 3, 4]);
  }

  @override
  Future<void> cancel() async {
    cancels++;
    recording = false;
  }

  @override
  void dispose() => disposed = true;
}


/// GET /tamra/board 응답 모양(장소 3곳: 양조장 · 식당 · 대략 좌표의 신화).
Map<String, dynamic> boardJson() => {
      'notice': '학습용 데이터입니다.',
      'safety': '만 19세 이상만 시음하세요. 마셨다면 운전하지 마세요.',
      'built': '2026-12-04',
      'total': 3,
      'items': [
        {
          'id': 'saemju', 'kind': 'brewery', 'region': 'west', 'name': '제주샘주', 'address': '제주 한경면', 'tel': '064-799-4225',
          'location': {'lat': 33.44, 'lng': 126.33, 'precision': 'precise'}, 'summary': '고소리술을 빚는 곳', 'hours': '10:00~17:00',
          'status': 'open', 'highlight': {'name': '고소리술', 'note': '대표'},
          'sources': [{'label': '공식 안내', 'url': 'https://example.com/saemju'}],
        },
        {
          'id': 'momguk', 'kind': 'food', 'region': 'east', 'name': '몸국집', 'address': '제주시', 'tel': null,
          'location': {'lat': 33.5, 'lng': 126.5, 'precision': 'precise'}, 'summary': '몸국', 'hours': null,
          'status': null, 'highlight': null, 'sources': [],
        },
        {
          'id': 'sol', 'kind': 'myth', 'region': 'south', 'name': '솔하르방', 'address': '', 'tel': null,
          'location': {'lat': 33.25, 'lng': 126.56, 'precision': 'approx'}, 'summary': '신화', 'hours': null,
          'status': null, 'highlight': null, 'sources': [{'label': '이야기', 'url': null}],
        },
      ],
    };
