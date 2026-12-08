// TAMRA 화면의 계산만 모은 파일(화면 · 저장소 · 서버를 부르지 않는 순수 함수).
// 웹의 web/public/tamra/planner.js 와 같은 규칙입니다. 화면 없이 test/tamra_planner_test.dart 로 확인합니다.

import '../models/dialect.dart';
import '../models/tamra.dart';
import 'tamra_content.dart';

/// 구글 지도 길찾기 주소에 넣을 수 있는 곳(목적지 1 + 거쳐 가는 곳 9).
const int maxMapStops = 10;

/// 한국어 조사 '로/으로'. 받침이 없거나 ㄹ 받침이면 '로', 다른 받침이면 '으로', 한글이 아니면 '(으)로'.
String ro(String word) {
  final trimmed = word.trim();
  if (trimmed.isEmpty) return '(으)로';
  final code = trimmed.runes.last - 0xAC00;
  if (code < 0 || code > 11171) return '(으)로';
  final jong = code % 28;
  return jong == 0 || jong == 8 ? '로' : '으로';
}

/// 기사님께 보여 줄 한 줄. 예: "기사님, 성산일출봉으로 가 주세요."
String taxiLine(String name) => '기사님, $name${ro(name)} 가 주세요.';

/// 직원에게 보여 줄 한 줄. 술은 '병', 음식은 '인분'. 수량은 1 ~ 9 로 묶습니다.
String orderLine(String korean, int qty, String unit) =>
    '$korean ${clampQty(qty)}$unit 주세요.';

int clampQty(int qty) => qty.clamp(1, 9);

bool isSaved(List<TamraSaved> list, String id) => list.any((x) => x.id == id);

/// 담겨 있으면 빼고, 없으면 맨 뒤에 담은 새 목록. (원래 목록은 그대로)
List<TamraSaved> toggleSaved(List<TamraSaved> list, TamraItem item) =>
    isSaved(list, item.id)
    ? list.where((x) => x.id != item.id).toList()
    : [...list, TamraSaved.of(item)];

/// 지도 주소 한 개와, 몇 곳을 넣었는지 · 몇 곳을 뺐는지.
class MapsLink {
  const MapsLink({
    required this.url,
    required this.count,
    required this.skipped,
  });
  final Uri? url;
  final int count;
  final int skipped;
}

/// 지도에 찍을 글자. 위치가 있으면 좌표, 없으면 "이름 제주"로 찾게 합니다.
String _stopOf(TamraSaved x) => x.location != null
    ? '${x.location!.lat},${x.location!.lng}'
    : '${x.name.ko} 제주';

/// 담은 곳들을 구글 지도 한 주소로. 한 곳이면 검색, 두 곳 이상이면 길찾기(지금 위치에서 출발).
/// 지도 주소에는 10곳까지만 들어가므로 넘치는 것은 빼고 몇 곳을 뺐는지 함께 돌려줍니다.
MapsLink mapsUrl(List<TamraSaved> items) {
  // 위치가 없는 신화는 지도에 찍을 곳이 아니라서 뺍니다(코스 카드로 이어 줌). 술 · 음식은 이름으로 찾게 둡니다.
  final mappable = items
      .where((x) => x.location != null || x.category != 'myth')
      .toList();
  if (mappable.isEmpty) return const MapsLink(url: null, count: 0, skipped: 0);
  final stops = mappable.take(maxMapStops).map(_stopOf).toList();
  final skipped = mappable.length - stops.length;
  if (stops.length == 1) {
    return MapsLink(url: searchUrl(stops.first), count: 1, skipped: skipped);
  }
  final url = Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    'destination': stops.last,
    'travelmode': 'transit',
    'waypoints': stops.sublist(0, stops.length - 1).join('|'),
  });
  return MapsLink(url: url, count: stops.length, skipped: skipped);
}

/// 구글 지도 검색 주소(한 곳).
Uri searchUrl(String query) =>
    Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': query});

/// item.related 의 id → 항목. 목록(index)에 없는 것은 조용히 뺍니다.
List<TamraItem> relatedItems(TamraItem item, Map<String, TamraItem> index) => [
  for (final id in item.related)
    if (index[id] != null) index[id]!,
];

/// 술 종류 → 장소 이름 갈래. 카드 딱지에 "📍 와이너리 · 와인"처럼 장소임을 보이려는 것.
/// 전통주 · 소주 = maker(양조장), 와인 · 과실주 = winery(와이너리), 맥주 = brewery(브루어리). 모르는 종류는 maker.
String placeType(String kind) => switch (kind) { 'wine' || 'fruit' => 'winery', 'beer' => 'brewery', _ => 'maker' };

/// 투어 · 시음 · 구매 한 칸의 상태: yes(✓) · no(✕) · unknown(⏳ 확인 못 함).
String factState(TamraBreweryFact fact) => switch (fact.ok) { true => 'yes', false => 'no', null => 'unknown' };

/// 투어 한 가지의 보여 줄 칸(웹 planner.js 의 tourRows 와 같음). 요금 · 시간은 늘 보이고(값이 없으면 value 가 null → "예약 페이지에서 확인"),
/// 소요 · 인원 · 나이 · 언어는 값이 있을 때만.
List<({String key, String? value})> tourRows(TamraBreweryTour t) {
  final all = <String, String?>{
    'price': t.price, 'schedule': t.schedule, 'duration': t.duration, 'group': t.group, 'age': t.age, 'language': t.language,
  };
  return [
    for (final e in all.entries)
      if (e.value != null || e.key == 'price' || e.key == 'schedule') (key: e.key, value: e.value),
  ];
}

/// 서버가 붙여 준 "근처 더 보기"(웹 planner.js 의 autoNearRows 와 같음). 이름이 있고 거리가 올바른 줄만 가까운 순으로.
List<TamraBreweryAutoNear> autoNearRows(TamraBrewery b) {
  final rows = [for (final n in b.nearbyAuto) if (n.name.isNotEmpty && n.distanceKm.isFinite && n.distanceKm >= 0) n];
  rows.sort((a, c) => a.distanceKm.compareTo(c.distanceKm));
  return rows;
}

/// 거리 숫자만(7.0 → "7", 5.8 → "5.8"). 단위와 "약" 은 문구에서 붙입니다.
String kmNumber(double km) => km == km.roundToDouble() ? km.toInt().toString() : km.toString();

/// 예약 주소. 예약을 대신하지 않고 https 주소로 연결만 합니다. https 가 아니거나 없으면 null.
Uri? tourBookingUrl(TamraBreweryTour t) {
  final url = t.bookingUrl;
  if (url == null || !RegExp(r'^https://\S+$').hasMatch(url)) return null;
  return Uri.tryParse(url);
}

/// 영어 투어 문의 메일 초안. 문의 주소가 있는 투어만(없으면 null). 제목에 [Tour] 또는 [Tasting Class].
Uri? tourMailto(TamraBreweryTour t, TamraBrewery b) {
  final email = t.inquiryEmail;
  if (email == null || email.isEmpty) return null;
  final tag = t.kind == 'class' ? 'Tasting Class' : 'Tour';
  final subject = '[$tag] English tour request - ${b.name}';
  final body = [
    'Hello,', '',
    'I would like to book an English-language session: ${t.name} at ${b.name}.', '',
    'Date:', 'Time:', 'Number of people:', 'Language: English', '', 'Thank you.',
  ].join('\n');
  return Uri(scheme: 'mailto', path: email, query: 'subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}');
}

/// 하루 코스 요일 키(서버 `day` 값과 같음, 웹 planner.js 와 같은 규칙). DateTime.weekday 는 월요일이 1.
const courseDays = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
String todayKey(DateTime d) => courseDays[d.weekday - 1];

/// 코스 계산용 숫자 칸(여는 요일)이 있는 양조장만 코스를 짤 수 있습니다.
bool courseAvailable(TamraBrewery b) => b.openDays.isNotEmpty;

/// 그 요일에 있는 투어(days 칸이 있는 것만).
List<TamraBreweryTour> toursOnDay(TamraBrewery b, String day) => [for (final t in b.tours) if (t.days.contains(day)) t];

/// 술 종류 → 아카이브의 하위 분류. 전통주 · 소주는 spirit, 와인 · 과실주는 winery, 맥주는 brewery.
const _breweryGroup = {'traditional': 'spirit', 'soju': 'spirit', 'wine': 'winery', 'fruit': 'winery', 'beer': 'brewery'};

/// 고른 하위 분류([group], 빈 글이면 전체) · 코스([course], 빈 글이면 모든 코스)에 맞는 술 빚는 곳.
/// 날씨는 받지 않습니다 — 양조장은 어느 날씨에도 방문할 수 있어서.
List<TamraBrewery> breweriesFor(List<TamraBrewery> list, String group, String course) => [
  for (final b in list)
    if ((group.isEmpty || _breweryGroup[b.kind] == group) && (course.isEmpty || b.course == course)) b,
];

/// 아카이브 분류(큰 분류 + 양조장 하위 분류) → 무엇을 보여 줄지. 웹 planner.js 의 archiveView 와 같습니다.
/// 큰 분류: '' 전체 · maker 양조장 · myth · food · place. 하위: '' · spirit(전통주·소주) · winery(와인·과실주) · brewery(맥주).
/// [fetchCategory] 가 null 이면 서버 샘플 목록을 받지 않습니다(와인 · 맥주 샘플은 없어서).
({String? fetchCategory, bool showMakers, String makerGroup}) archiveView(String category, String sub) {
  if (category == 'maker') {
    final noSamples = sub == 'winery' || sub == 'brewery';
    return (fetchCategory: noSamples ? null : 'spirit', showMakers: true, makerGroup: sub);
  }
  return (fetchCategory: category, showMakers: category.isEmpty, makerGroup: '');
}

/// 아카이브 목록을 한꺼번에 띄우지 않고 이만큼씩 한 쪽으로 나눠 보여 줍니다. 웹 planner.js 의 ARCHIVE_PAGE 와 같습니다.
const int archivePage = 6;

/// [list] 의 [page] 쪽(1부터, 범위 밖이면 가까운 쪽)만 잘라 주고, 전체 쪽 수도 알려 줍니다.
({List<T> items, int page, int pages}) pageSlice<T>(List<T> list, int page) {
  final pages = list.isEmpty ? 1 : (list.length + archivePage - 1) ~/ archivePage;
  final p = page < 1 ? 1 : (page > pages ? pages : page);
  final from = (p - 1) * archivePage;
  final to = from + archivePage > list.length ? list.length : from + archivePage;
  return (items: list.sublist(from, to), page: p, pages: pages);
}

/// 번호 줄에 그릴 번호: 1 · 2 · 3 · 지금 쪽과 앞뒤 · 마지막 쪽. 건너뛴 자리는 null(…). 6쪽 이하면 모두 보여 줍니다.
List<int?> pageNumbers(int page, int pages) {
  if (pages <= 6) return [for (var i = 1; i <= pages; i++) i];
  final shown = <int>{1, 2, 3, page - 1, page, page + 1, pages}.where((n) => n >= 1 && n <= pages).toList()..sort();
  final out = <int?>[];
  for (var i = 0; i < shown.length; i++) {
    if (i > 0 && shown[i] - shown[i - 1] > 1) out.add(null);
    out.add(shown[i]);
  }
  return out;
}

/// 기념 카드의 한 줄: 어느 신의 코스에서 무엇을 찍었는지.
class StampRow {
  const StampRow({
    required this.id,
    required this.emoji,
    required this.deity,
    required this.visited,
  });
  final String id;
  final String emoji;
  final String deity;
  final List<String> visited;
}

/// 스탬프 기록 → 기념 카드에 적을 줄. [stamps] 는 { 코스 id: [양조장, 식당, 핫플] } 모양.
({List<StampRow> rows, int total}) stampRecord(
  Map<String, List<bool>> stamps,
  List<TamraCourse> courses,
  TamraLang lang,
) {
  final rows = <StampRow>[];
  for (final course in courses) {
    final got = stamps[course.id] ?? const [];
    final text = course.text(lang);
    final titles = [text.spirit, text.food, text.place];
    final visited = [
      for (var i = 0; i < titles.length; i++)
        if (i < got.length && got[i]) titles[i],
    ];
    if (visited.isNotEmpty) {
      rows.add(
        StampRow(
          id: course.id,
          emoji: course.emoji,
          deity: text.deity,
          visited: visited,
        ),
      );
    }
  }
  return (rows: rows, total: rows.fold(0, (sum, r) => sum + r.visited.length));
}

// ---- AI 신탁 플래너(POST /tamra/oracle) 요청 만들기 — 웹 planner.js 와 같은 규칙 ----

/// 서버가 받는 자유 입력 길이(api: ai_guard.MAX_CHAT_CHARS).
const int noteMax = 500;

/// 서버가 한 번에 받는 담은 항목 수.
const int maxListIds = 30;

/// 자유 입력을 한 줄로 다듬고 500자로 자릅니다.
String cleanNote(String? note) {
  final one = (note ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
  final chars = one.runes.toList();
  return chars.length <= noteMax ? one : String.fromCharCodes(chars.take(noteMax));
}

/// 예시 칩을 누르면 자유 입력 끝에 붙입니다. 이미 있으면 그대로.
String addNoteChip(String? note, String chip) {
  final now = cleanNote(note);
  if (now.contains(chip)) return now;
  return cleanNote(now.isEmpty ? chip : '$now, $chip');
}

/// 퀴즈 세 답 + STEP 4 문장 → 요청 본문. 셋 중 하나라도 비었으면 null(화면은 "모두 골라 주세요").
/// [asked] 는 이번 신탁에서 이미 되물은 횟수(서버는 대화를 저장하지 않아 화면이 알려 줌). 문장이 있을 때만 보냅니다.
Map<String, dynamic>? oracleRequest(Map<String, String?> answers, String? note, TamraLang lang, {int asked = 0}) {
  final flavor = answers['flavor'], scene = answers['scene'], pace = answers['pace'];
  if (flavor == null || scene == null || pace == null) return null;
  final text = cleanNote(note);
  return {
    'flavor': flavor, 'scene': scene, 'pace': pace, 'note': text, 'lang': lang.serverKey,
    if (text.isNotEmpty) 'asked': asked,
  };
}

/// 신탁 요청을 보낼 주소. STEP 4 가 비면 AI 없는 규칙 신탁(로그인 · 차감 없음), 문장이 있으면 Gemini 신탁,
/// 담은 항목으로 짜기는 기존 주소. (웹 planner.js 의 oraclePath 와 같음)
String oraclePath(Map<String, dynamic> body) {
  if (body['item_ids'] != null) return '/tamra/oracle';
  return (body['note'] as String? ?? '').isEmpty ? '/tamra/oracle-rule' : '/tamra/oracle-chat';
}

/// 이번 요청의 되묻기 횟수. 되물었을 때의 문장([askedNote])에 덧붙인 문장이면 이어 가고, 새 문장이면 0.
int askedFor(String? askedNote, String? note, int asked) {
  final before = cleanNote(askedNote);
  return before.isNotEmpty && cleanNote(note).startsWith(before) ? asked : 0;
}

/// 내 탐라 리스트 → 요청 본문("내 탐라 리스트로 코스 짜기"). 비었으면 null.
Map<String, dynamic>? listRequest(List<TamraSaved> list, String? note, TamraLang lang) {
  if (list.isEmpty) return null;
  return {
    'item_ids': [for (final x in list.take(maxListIds)) x.id],
    'note': cleanNote(note),
    'lang': lang.serverKey,
  };
}

/// 신탁 일정의 하루 → 구글 지도 대중교통 길찾기. [index] 는 응답의 items 를 id → 항목으로 만든 표.
MapsLink dayMaps(TamraOracleDay day, Map<String, TamraItem> index) => mapsUrl([
  for (final s in day.slots)
    if (index[s.itemId] != null) TamraSaved.of(index[s.itemId]!),
]);

// ---- AI 이용 규칙(로그인 · 하루 무료 횟수 · 내 키 · 분당 제한) — 웹 planner.js 의 aiErrorKey · waitSeconds · quotaView 와 같은 규칙 ----

/// AI 요청이 막힌 까닭. 화면은 까닭마다 다른 안내와 다음 행동(로그인 · 내 키 설정 · 다시 시도)을 보여 줍니다.
enum AiBlock { login, quotaOut, slowDown, botCheck, blocked }

/// 응답 코드 + 서버의 code → 막힌 까닭. AI 규칙 때문이 아니면(예: 422, 서버 꺼짐) null.
AiBlock? aiBlockOf(int? status, String? code) => switch (status) {
      401 => AiBlock.login,
      429 => code == 'quota_exhausted' ? AiBlock.quotaOut : AiBlock.slowDown,
      403 => code == 'bot_check_failed' ? AiBlock.botCheck : AiBlock.blocked,
      _ => null,
    };

/// "n초 뒤에 다시" 의 n. 서버가 준 retry_after(초)를 쓰고, 없거나 0 이하면 60초.
int waitSeconds(int? retryAfter) => (retryAfter != null && retryAfter > 0) ? retryAfter : 60;

/// AI 버튼 옆 한 줄의 모양. login: 로그인 필요 · own: 내 키로 이용 중 · free: 무료 n/5 남음 · out: 다 씀 · unknown: 아직 모름.
enum QuotaKind { login, own, free, out, unknown }

typedef QuotaView = ({QuotaKind kind, int remaining, int limit});

QuotaView quotaView(AiQuota? quota, {required bool loggedIn, required bool hasUserKey}) {
  if (!loggedIn) return (kind: QuotaKind.login, remaining: 0, limit: 0);
  if (hasUserKey) return (kind: QuotaKind.own, remaining: 0, limit: 0);
  if (quota == null) return (kind: QuotaKind.unknown, remaining: 0, limit: 0);
  final remaining = quota.remaining < 0 ? 0 : quota.remaining;
  return (kind: remaining > 0 ? QuotaKind.free : QuotaKind.out, remaining: remaining, limit: quota.limit);
}

// ---- 메뉴판 읽기 결과 다루기 — 웹 planner.js 의 scanCounts · chooseCandidate · rejectCandidates · menuErrorKey 와 같은 규칙 ----

/// 결과별 개수. 화면 위쪽 "✅ 3 · 🤔 1 · ❌ 1" 에 씁니다.
({int matched, int confirm, int unknown}) scanCounts(List<TamraMenuLine> items) => (
      matched: items.where((x) => x.status == 'matched').length,
      confirm: items.where((x) => x.status == 'confirm').length,
      unknown: items.where((x) => x.status == 'unknown').length,
    );

/// "혹시 ○○인가요?" 에서 후보를 고르면 그 줄을 성공으로. 후보에 없는 id 면 그대로(원래 목록은 바꾸지 않음).
List<TamraMenuLine> chooseCandidate(List<TamraMenuLine> items, int index, String menuId) {
  if (index < 0 || index >= items.length) return items;
  final line = items[index];
  final menu = line.candidates.where((c) => c.id == menuId).firstOrNull;
  if (menu == null) return items;
  return [
    for (var i = 0; i < items.length; i++)
      i == index ? TamraMenuLine(original: line.original, price: line.price, status: 'matched', menu: menu) : items[i],
  ];
}

/// "아니에요"를 누르면 그 줄을 실패(사전에 없는 메뉴)로.
List<TamraMenuLine> rejectCandidates(List<TamraMenuLine> items, int index) {
  if (index < 0 || index >= items.length) return items;
  final line = items[index];
  return [
    for (var i = 0; i < items.length; i++)
      i == index ? TamraMenuLine(original: line.original, price: line.price, status: 'unknown') : items[i],
  ];
}

/// AI 규칙(로그인 · 횟수 · 봇)이 아닌 메뉴판 읽기 오류의 갈래. 화면이 갈래마다 다른 안내를 보여 줍니다.
/// retake: 못 읽음 · 사진이 아님(422) · tooLarge(413) · notReady: 서버에 AI 키 없음(503) · aiDown(502) · offline: 서버에 닿지 못함.
enum ScanError { retake, tooLarge, notReady, aiDown, offline, badPhoto }

ScanError scanErrorOf(int? status) => switch (status) {
      422 => ScanError.retake,
      413 => ScanError.tooLarge,
      503 => ScanError.notReady,
      502 => ScanError.aiDown,
      _ => ScanError.offline,
    };

/// 사진 앞부분 바이트로 서버가 받는 종류(jpeg · png · webp)를 알아냅니다. 그 밖이면 null(사진이 아님 · 지원 안 함).
/// 갤러리에서 고른 사진은 PNG · WEBP 일 수 있어서 이름이 아니라 내용으로 가립니다.
String? mediaTypeOf(List<int> bytes) {
  bool starts(List<int> sig, [int at = 0]) =>
      bytes.length >= at + sig.length && [for (var i = 0; i < sig.length; i++) bytes[at + i] == sig[i]].every((x) => x);
  if (starts([0xFF, 0xD8, 0xFF])) return 'image/jpeg';
  if (starts([0x89, 0x50, 0x4E, 0x47])) return 'image/png';
  if (starts([0x52, 0x49, 0x46, 0x46]) && starts([0x57, 0x45, 0x42, 0x50], 8)) return 'image/webp';
  return null;
}

/// 서버가 받는 사진 크기 상한(4MB). 넘으면 보내지 않고 "너무 커요"를 보여 줍니다.
const photoMaxBytes = 4 * 1024 * 1024;

// ── 제주어 사전: 분류 묶음 · 거르기 (웹 planner.js 의 dialectGroup · filterDialect 와 같은 규칙) ──

/// 분류 이름의 첫 마디('바다·해녀' → '바다'). 단추가 너무 많아지지 않게 묶습니다.
String dialectGroup(String category) => category.split(RegExp(r'\s*[·・]\s*')).first;

/// 항목에 실제로 있는 묶음을 처음 나온 순서대로.
List<String> dialectGroups(List<DialectEntry> items) => {for (final i in items) dialectGroup(i.category)}.toList();

/// 묶음(빈 값이면 전체)과 검색어(제주어 · 다른 표기 · 뜻 · 설명 · 영어 어디든)로 거릅니다. 대소문자 · 앞뒤 공백은 무시.
List<DialectEntry> filterDialect(List<DialectEntry> items, String group, String query) {
  final q = query.trim().toLowerCase();
  return [
    for (final i in items)
      if ((group.isEmpty || dialectGroup(i.category) == group) &&
          (q.isEmpty || [i.word, ...i.also, i.standard, i.explain, i.en].any((t) => t.toLowerCase().contains(q))))
        i,
  ];
}

// ── 여행 제주어: 분류 · 거르기 (웹 planner.js 의 travelCategories · filterTravel 과 같은 규칙) ──

/// 분류를 처음 나온 순서대로 한 번씩.
List<String> travelCategories(List<TravelPhrase> items) => {for (final i in items) i.category}.toList();

/// 분류(빈 값이면 전체)로 거릅니다.
List<TravelPhrase> filterTravel(List<TravelPhrase> items, String category) =>
    [for (final i in items) if (category.isEmpty || i.category == category) i];

// ── 제주어 글자 번역: 오류 갈래 ──
enum TranslateError { bad, notReady, aiDown, offline }

/// 서버 상태 번호 → 화면 문구 갈래(401 · 429 · 403 은 AI 이용 규칙이라 [aiBlockOf] 가 먼저 가려냅니다).
TranslateError translateErrorOf(int? status) => switch (status) {
      422 => TranslateError.bad,
      503 => TranslateError.notReady,
      502 => TranslateError.aiDown,
      _ => TranslateError.offline,
    };

/// 말하기 번역의 오류 갈래(422 는 "말소리를 못 알아들음", 413 은 "너무 김").
enum ListenError { noVoice, tooLong, notReady, aiDown, offline }

ListenError listenErrorOf(int? status) => switch (status) {
      422 => ListenError.noVoice,
      413 => ListenError.tooLong,
      503 => ListenError.notReady,
      502 => ListenError.aiDown,
      _ => ListenError.offline,
    };

/// 말하기 녹음의 최대 길이(초) — 서버 · 웹과 같음.
const voiceMaxSeconds = 30;

/// 번역할 글의 최대 글자 수(서버와 같음).
const translateMaxChars = 500;
