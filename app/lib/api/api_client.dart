// 서버와 통하는 유일한 문: 화면과 컨트롤러는 http 를 직접 부르지 않고 여기 메서드만 씁니다.
// 새 서버 주소를 쓰려면 docs/api.md 를 먼저 고치고 이 파일에 메서드를 하나 더하세요.

import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/cursor_page.dart';
import '../models/dialect.dart';
import '../models/itinerary.dart';
import '../models/spot.dart';
import '../models/tamra.dart';
import '../models/tamra_board.dart';
import '../models/topic.dart';
import '../models/trip.dart';
import '../models/usage.dart';
import '../models/weather.dart';
import '../tamra/tamra_planner.dart' as planner;

/// 서버가 돌려준 오류(또는 서버에 닿지 못한 상황)를 한국어 메시지로 담습니다.
class ApiException implements Exception {
  final String message;
  final int? statusCode; // 서버에 닿지 못했으면 null

  /// AI 규칙으로 막혔을 때 서버가 주는 까닭(quota_exhausted · rate_limited · bot_check_failed · bad_origin).
  final String? code;

  /// 몇 초 뒤에 다시 해도 되는지(서버의 retry_after). 없으면 null.
  final int? retryAfter;

  const ApiException(this.message, {this.statusCode, this.code, this.retryAfter});

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

/// 로그인한 사용자의 액세스 토큰을 돌려주는 함수. 로그아웃 상태면 null.
typedef TokenProvider = String? Function();

/// 설정 화면에 넣은 내 AI 키를 돌려주는 함수. 넣지 않았으면 null.
typedef AiKeyProvider = String? Function();

/// 서버(FastAPI)와 통하는 **유일한 문**. docs/api.md 의 주소를 하나씩 메서드로 만들었습니다.
/// 화면과 컨트롤러는 http 를 직접 부르지 않고 여기 메서드(getSpots, plan, saveTrip …)만 씁니다.
/// 서버 오류는 모두 한국어 메시지를 담은 [ApiException] 으로 바뀌어 나옵니다.
/// [client] 를 밖에서 넣을 수 있게 해 두면 테스트에서 가짜 서버를 꽂을 수 있습니다.
class ApiClient {
  final http.Client _client;
  final String baseUrl;
  final TokenProvider? tokenProvider;
  final AiKeyProvider? aiKeyProvider;

  ApiClient({http.Client? client, String? baseUrl, this.tokenProvider, this.aiKeyProvider})
      : _client = client ?? http.Client(),
        baseUrl = baseUrl ?? Config.apiUrl;

  // ---- 공개 주소 ----

  Future<Meta> getMeta() async => Meta.fromJson(await _get('/meta') as Map<String, dynamic>);

  Future<SpotPage> getSpots({
    String? q,
    String? theme,
    String? area,
    String? category,
    bool? indoor,
    int? cursor, // 앞 응답의 next_cursor. 처음에는 null
    int size = 20,
  }) async {
    // 비어 있는 조건은 아예 보내지 않습니다.
    final query = <String, String>{
      if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
      if (theme != null && theme.isNotEmpty) 'theme': theme,
      if (area != null && area.isNotEmpty) 'area': area,
      if (category != null && category.isNotEmpty) 'category': category,
      if (indoor != null) 'indoor': indoor.toString(),
      if (cursor != null) 'cursor': '$cursor',
      'size': '$size',
    };
    return SpotPage.fromJson(await _get('/spots', query: query) as Map<String, dynamic>);
  }

  Future<Spot> getSpot(int id) async => Spot.fromJson(await _get('/spots/$id') as Map<String, dynamic>);

  /// 이 장소에서 가까운 추천 식당(가까운 순).
  Future<List<NearbySpot>> getNearbyRestaurants(int id, {int size = 4}) async {
    final json = await _get('/spots/$id/restaurants', query: {'size': '$size'}) as List;
    return json.map((e) => NearbySpot.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Weather> getWeather() async => Weather.fromJson(await _get('/weather') as Map<String, dynamic>);

  Future<PlanResult> plan({
    required String message,
    int days = 2,
    String? companions,
    String? startDate,
  }) async {
    final body = <String, dynamic>{
      'message': message,
      'days': days,
      if (companions != null && companions.isNotEmpty) 'companions': companions,
      if (startDate != null && startDate.isNotEmpty) 'start_date': startDate,
    };
    // 내 AI 키가 있으면 AI 요청에만 함께 보냅니다(다른 주소에는 붙이지 않습니다). 서버는 저장하지 않습니다.
    return PlanResult.fromJson(await _send('POST', '/agent/plan', body: body, headers: _aiKeyHeader()) as Map<String, dynamic>);
  }

  /// 내 AI 키가 쓸 수 있는 키인지 서버에 묻습니다.
  Future<({bool ok, String message})> checkAiKey(String key) async {
    final json = await _send('POST', '/agent/key-check', headers: {'X-Gemini-Key': key}) as Map<String, dynamic>;
    return (ok: json['ok'] == true, message: (json['message'] ?? '') as String);
  }

  // ---- 기업 주제 (로그인 없이) ----

  Future<List<Topic>> getTopics() async {
    final json = await _get('/topics') as List;
    return json.map((e) => Topic.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<CoastTour> getCoastTour() async => CoastTour.fromJson(await _get('/topics/coast') as Map<String, dynamic>);

  /// [lang]: en · ja · zh. 서버가 모르는 값은 영어로 돌려줍니다.
  Future<GlobalGuide> getGlobalGuide({String lang = 'en'}) async =>
      GlobalGuide.fromJson(await _get('/topics/global', query: {'lang': lang}) as Map<String, dynamic>);

  /// [month] 가 null 이면 서버가 이번 달로 정합니다.
  Future<LocalGuide> getLocalGuide({int? month}) async => LocalGuide.fromJson(
      await _get('/topics/local', query: {if (month != null) 'month': '$month'}) as Map<String, dynamic>);

  // ---- TAMRA JEJU (로그인 없이) ----

  /// TAMRA 샘플(신화 · 전통주 · 향토음식 · 장소). 비어 있는 조건은 보내지 않습니다.
  /// [category]: myth · spirit · food · place / [course]: 코스 id / [weather]: rain · wind · clear
  Future<TamraList> getTamraItems({String? category, String? course, String? weather}) async {
    final query = <String, String>{
      if (category != null && category.isNotEmpty) 'category': category,
      if (course != null && course.isNotEmpty) 'course': course,
      if (weather != null && weather.isNotEmpty) 'weather': weather,
    };
    return TamraList.fromJson(await _get('/tamra/items', query: query) as Map<String, dynamic>);
  }

  /// 술 빚는 곳(양조장 · 와이너리 · 브루어리) 목록. 로그인 없이.
  Future<TamraBreweryList> getTamraBreweries() async =>
      TamraBreweryList.fromJson(await _get('/tamra/breweries') as Map<String, dynamic>);

  /// 양조장 하루 코스(투어 시각에 맞춘 시간표). 로그인 없이.
  Future<TamraDayCourse> getTamraBreweryCourse(String id, {required String day, String? tour, String? at}) async =>
      TamraDayCourse.fromJson(await _get('/tamra/breweries/$id/course', query: {
        'day': day,
        if (tour != null && tour.isNotEmpty) 'tour': tour,
        if (at != null && at.isNotEmpty) 'at': at,
      }) as Map<String, dynamic>);

  /// TAMRA 지도에 찍을 장소 20곳. 로그인 없이.
  Future<BoardList> getTamraBoard() async => BoardList.fromJson(await _get('/tamra/board') as Map<String, dynamic>);

  /// 내가 "다녀왔어요"로 표시한 장소 id(로그인 필요).
  Future<Set<String>> getMyTamraVisits() async {
    final json = await _get('/me/tamra/visits') as Map<String, dynamic>;
    return {for (final id in (json['place_ids'] as List? ?? const [])) id as String};
  }

  /// 다녀온 곳으로 표시(PUT) · 표시 지우기(DELETE). 이미 그 상태여도 서버는 성공으로 답합니다.
  Future<void> markTamraVisit(String placeId) async {
    await _send('PUT', '/me/tamra/visits/${Uri.encodeComponent(placeId)}');
  }

  Future<void> unmarkTamraVisit(String placeId) async {
    await _send('DELETE', '/me/tamra/visits/${Uri.encodeComponent(placeId)}');
  }

  /// 제주어 사전. 로그인 없이.
  Future<DialectList> getTamraDialect() async =>
      DialectList.fromJson(await _get('/tamra/dialect') as Map<String, dynamic>);

  /// 여행 제주어 추천. 로그인 없이.
  Future<TravelList> getTamraDialectTravel() async =>
      TravelList.fromJson(await _get('/tamra/dialect/travel') as Map<String, dynamic>);

  // ---- TAMRA AI 기능 (로그인 필요 — docs/api.md 의 "AI 기능 공통 규칙") ----

  /// AI 신탁 플래너. body 는 tamra_planner.oracleRequest / listRequest 가 만든 것.
  /// 주소는 tamra_planner.oraclePath 가 고릅니다: STEP 4 가 비면 규칙 신탁(로그인 · 차감 없음), 문장이 있으면 Gemini 신탁.
  /// 로그인 토큰은 _send 가 붙이고, 내 AI 키가 있으면 AI 요청에 함께 보냅니다(무료 횟수를 차감하지 않음).
  /// 앱은 Origin 을 보내지 않아 서버가 Turnstile 확인을 건너뜁니다.
  Future<TamraOracle> postTamraOracle(Map<String, dynamic> body) async {
    final path = planner.oraclePath(body);
    final headers = path == '/tamra/oracle-rule' ? null : _aiKeyHeader();
    return TamraOracle.fromJson(await _send('POST', path, body: body, headers: headers) as Map<String, dynamic>);
  }

  /// 메뉴판 사진 읽기. [imageBase64] 는 `data:` 머리말 없는 base64, 사진은 서버에 저장되지 않습니다.
  /// 로그인이 필요하고, 내 AI 키가 있으면 함께 보냅니다(무료 횟수를 차감하지 않음).
  Future<TamraMenuResult> postTamraMenuDecode(String imageBase64, {String mediaType = 'image/jpeg'}) async {
    final body = {'image': imageBase64, 'media_type': mediaType};
    return TamraMenuResult.fromJson(
        await _send('POST', '/tamra/menu-decode', body: body, headers: _aiKeyHeader()) as Map<String, dynamic>);
  }

  /// 제주어 글자 번역(양방향). 로그인이 필요하고, 내 AI 키가 있으면 함께 보냅니다(무료 횟수를 차감하지 않음).
  /// 글은 번역에만 쓰고 서버에 저장하지 않습니다.
  Future<DialectTranslation> postTamraDialectTranslate(String text) async =>
      DialectTranslation.fromJson(await _send('POST', '/tamra/dialect/translate', body: {'text': text}, headers: _aiKeyHeader()) as Map<String, dynamic>);

  /// 제주 말 음성 번역: 16kHz 모노 WAV 를 보내면 AI 가 들은 글(`heard`)과 번역을 돌려줍니다.
  /// 소리는 번역에만 쓰고 서버에 저장하지 않으며, 무료 횟수는 글자 번역과 함께 셉니다.
  Future<DialectTranslation> postTamraDialectListen(Uint8List wav) async => DialectTranslation.fromJson(
      await _send('POST', '/tamra/dialect/listen', body: {'audio': base64Encode(wav), 'media_type': 'audio/wav'}, headers: _aiKeyHeader()) as Map<String, dynamic>);

  /// 오늘 남은 무료 AI 이용 횟수(신탁 · 메뉴판 읽기 합산).
  Future<AiQuota> getAiQuota() async => AiQuota.fromJson(await _get('/tamra/ai-quota') as Map<String, dynamic>);

  Map<String, String>? _aiKeyHeader() {
    final aiKey = aiKeyProvider?.call();
    return (aiKey != null && aiKey.isNotEmpty) ? {'X-Gemini-Key': aiKey} : null;
  }

  // ---- 로그인이 필요한 주소 ----

  Future<Map<String, dynamic>> getMe() async => await _get('/me') as Map<String, dynamic>;

  /// 내 AI 사용량(최근 [days] 일). 로그인이 필요합니다.
  Future<UsageReport> getMyAiUsage({int days = 30}) async =>
      UsageReport.fromJson(await _get('/me/ai-usage', query: {'days': '$days'}) as Map<String, dynamic>);

  /// 찜한 곳 한 묶음. 정지된 계정은 403 + 서버 문구가 ApiException 으로 나옵니다.
  Future<CursorPage<Spot>> getFavorites({int? cursor, int size = 20}) async {
    final json = await _get('/me/favorites', query: _cursorQuery(cursor, size)) as Map<String, dynamic>;
    return CursorPage.fromJson(json, Spot.fromJson);
  }

  /// 이 한 곳을 찜했는지. 찜 목록은 나뉘어 오므로 목록에서 찾지 않고 따로 묻습니다.
  Future<bool> hasFavorite(int spotId) async {
    final json = await _get('/me/favorites/$spotId') as Map<String, dynamic>;
    return json['favorite'] == true;
  }

  Future<void> addFavorite(int spotId) async {
    await _send('POST', '/me/favorites', body: {'spot_id': spotId});
  }

  Future<void> removeFavorite(int spotId) async {
    await _send('DELETE', '/me/favorites/$spotId');
  }

  /// 저장한 일정 한 묶음(최근 저장한 순).
  Future<CursorPage<Trip>> getTrips({int? cursor, int size = 20}) async {
    final json = await _get('/me/trips', query: _cursorQuery(cursor, size)) as Map<String, dynamic>;
    return CursorPage.fromJson(json, Trip.fromJson);
  }

  Map<String, String> _cursorQuery(int? cursor, int size) => {
        if (cursor != null) 'cursor': '$cursor',
        'size': '$size',
      };

  Future<Trip> saveTrip({required String title, required List<ItineraryDay> itinerary}) async {
    final body = {'title': title, 'itinerary': itinerary.map((d) => d.toJson()).toList()};
    return Trip.fromJson(await _send('POST', '/me/trips', body: body) as Map<String, dynamic>);
  }

  Future<void> deleteTrip(int id) async {
    await _send('DELETE', '/me/trips/$id');
  }

  // ---- 공통 처리 ----

  Future<dynamic> _get(String path, {Map<String, String>? query}) => _send('GET', path, query: query);

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    Map<String, String>? headers,
  }) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: (query == null || query.isEmpty) ? null : query);
    final request = http.Request(method, uri);
    request.headers['Accept'] = 'application/json';
    if (headers != null) request.headers.addAll(headers);
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }
    // 로그인 상태면 토큰을 붙입니다. 공개 주소에 붙어도 서버는 무시합니다.
    final token = tokenProvider?.call();
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    final http.Response response;
    try {
      response = await http.Response.fromStream(await _client.send(request).timeout(const Duration(seconds: 60)));
    } catch (_) {
      // 서버가 꺼져 있거나 주소가 틀린 경우. 앱이 죽지 않고 안내 문구를 보여 주게 합니다.
      throw const ApiException('서버에 연결할 수 없어요. 잠시 후 다시 시도해 주세요.');
    }

    // 한글이 깨지지 않도록 바이트를 직접 UTF-8 로 풉니다.
    final text = utf8.decode(response.bodyBytes);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.statusCode == 204 || text.isEmpty) return null;
      return jsonDecode(text);
    }
    final extra = _codeOf(text);
    throw ApiException(_detailOf(text, response.statusCode),
        statusCode: response.statusCode, code: extra.code, retryAfter: extra.retryAfter);
  }

  /// AI 규칙 거절 본문 `{detail, code, retry_after}` 에서 code · retry_after 를 꺼냅니다. 없으면 null.
  ({String? code, int? retryAfter}) _codeOf(String text) {
    try {
      final json = jsonDecode(text);
      if (json is Map) {
        final code = json['code'];
        final wait = json['retry_after'];
        return (code: code is String ? code : null, retryAfter: wait is num ? wait.ceil() : null);
      }
    } catch (_) {}
    return (code: null, retryAfter: null);
  }

  /// 오류 본문 `{detail: "..."}` 에서 설명을 꺼냅니다. 모양이 다르면 기본 문구.
  String _detailOf(String text, int status) {
    try {
      final json = jsonDecode(text);
      if (json is Map && json['detail'] is String) return json['detail'] as String;
    } catch (_) {}
    if (status == 401) return '로그인이 필요해요.';
    if (status == 404) return '찾을 수 없어요.';
    if (status == 503) return '지금은 이 기능을 쓸 수 없어요. 잠시 후 다시 시도해 주세요.';
    return '문제가 생겼어요. (오류 $status)';
  }

  void close() => _client.close();
}
