// TAMRA 서버 응답(GET /tamra/items)의 모양. docs/api.md · api/schemas.py 의 TamraItem 과 같습니다.

/// 세 언어로 된 서버 글. 화면이 고른 언어 키(ko · en · zh)로 꺼냅니다.
class TamraName {
  const TamraName({required this.ko, required this.en, required this.zh});
  final String ko;
  final String en;
  final String zh;

  /// [key] 는 TamraLang.serverKey. 그 언어 글이 비어 있으면 한국어로.
  String pick(String key) {
    final text = switch (key) { 'en' => en, 'zh' => zh, _ => ko };
    return text.isEmpty ? ko : text;
  }

  factory TamraName.fromJson(Map<String, dynamic> j) =>
      TamraName(ko: (j['ko'] ?? '') as String, en: (j['en'] ?? '') as String, zh: (j['zh'] ?? '') as String);

  Map<String, dynamic> toJson() => {'ko': ko, 'en': en, 'zh': zh};
}

class TamraLocation {
  const TamraLocation(this.lat, this.lng);
  final double lat;
  final double lng;

  factory TamraLocation.fromJson(Map<String, dynamic> j) =>
      TamraLocation((j['lat'] as num).toDouble(), (j['lng'] as num).toDouble());

  Map<String, dynamic> toJson() => {'lat': lat, 'lng': lng};
}

/// 사진과 출처. [shows] 는 사진이 실제로 보여 주는 것(빙떡 자리에 메밀 사진처럼 다를 수 있어 따로 적음).
class TamraImage {
  const TamraImage({required this.url, required this.shows, required this.license, required this.author, required this.sourceUrl});
  final String url;
  final String shows;
  final String license;
  final String author;
  final String sourceUrl;

  factory TamraImage.fromJson(Map<String, dynamic> j) => TamraImage(
        url: j['url'] as String,
        shows: (j['shows'] ?? '') as String,
        license: (j['license'] ?? '') as String,
        author: (j['author'] ?? '') as String,
        sourceUrl: (j['source_url'] ?? '') as String,
      );
}

class TamraSource {
  const TamraSource({required this.type, required this.name, this.url});
  final String type; // public-data · sample
  final String name;
  final String? url;

  bool get isPublic => type == 'public-data';

  factory TamraSource.fromJson(Map<String, dynamic> j) =>
      TamraSource(type: j['type'] as String, name: (j['name'] ?? '') as String, url: j['url'] as String?);
}

class TamraItem {
  const TamraItem({
    required this.id,
    required this.category,
    required this.course,
    required this.name,
    required this.summary,
    required this.source,
    this.location,
    this.image,
    this.weather = const [],
    this.guide = const [],
    this.related = const [],
  });

  final String id;
  final String category; // myth · spirit · food · place
  final String course; // seolmundae · yeongdeung · jacheongbi
  final TamraName name;
  final TamraName summary;
  final TamraLocation? location;
  final TamraImage? image;
  final TamraSource source;
  final List<String> weather; // 어울리는 날씨: rain · wind · clear
  final List<String> guide; // 음주 여행 안내: transit · delivery · corkage
  final List<String> related; // 함께 보기 항목 id

  factory TamraItem.fromJson(Map<String, dynamic> j) => TamraItem(
        id: j['id'] as String,
        category: j['category'] as String,
        course: j['course'] as String,
        name: TamraName.fromJson(j['name'] as Map<String, dynamic>),
        summary: TamraName.fromJson(j['summary'] as Map<String, dynamic>),
        location: j['location'] == null ? null : TamraLocation.fromJson(j['location'] as Map<String, dynamic>),
        image: j['image'] == null ? null : TamraImage.fromJson(j['image'] as Map<String, dynamic>),
        source: TamraSource.fromJson(j['source'] as Map<String, dynamic>),
        weather: _strings(j['weather']),
        guide: _strings(j['guide']),
        related: _strings(j['related']),
      );
}

List<String> _strings(Object? v) => v is List ? v.map((e) => e.toString()).toList() : const [];

class TamraList {
  const TamraList({required this.notice, required this.total, required this.items});
  final String notice;
  final int total;
  final List<TamraItem> items;

  factory TamraList.fromJson(Map<String, dynamic> j) => TamraList(
        notice: (j['notice'] ?? '') as String,
        total: (j['total'] ?? 0) as int,
        items: [for (final e in j['items'] as List) TamraItem.fromJson(e as Map<String, dynamic>)],
      );
}

/// 술 빚는 곳(양조장 · 와이너리 · 브루어리)의 투어 · 시음 · 구매 한 칸. ok 가 null 이면 "확인 못 함"(⏳) — 추측해 채우지 않습니다.
class TamraBreweryFact {
  const TamraBreweryFact({required this.ok, required this.text, this.source});
  final bool? ok;
  final String text;
  final String? source;

  factory TamraBreweryFact.fromJson(Map<String, dynamic> j) =>
      TamraBreweryFact(ok: j['ok'] as bool?, text: (j['text'] ?? '') as String, source: j['source'] as String?);
}

class TamraBreweryNear {
  const TamraBreweryNear({required this.name, this.note = ''});
  final String name;
  final String note;

  factory TamraBreweryNear.fromJson(Map<String, dynamic> j) =>
      TamraBreweryNear(name: j['name'] as String, note: (j['note'] ?? '') as String);
}

class TamraBreweryLink {
  const TamraBreweryLink({required this.label, required this.url});
  final String label;
  final String url;

  factory TamraBreweryLink.fromJson(Map<String, dynamic> j) =>
      TamraBreweryLink(label: j['label'] as String, url: j['url'] as String);
}

/// 투어 · 체험 한 가지. 값이 null 이면 공식 자료에서 확인하지 못한 것(화면은 "예약 페이지에서 확인").
class TamraBreweryTour {
  const TamraBreweryTour({
    required this.id,
    required this.name,
    required this.kind,
    required this.source,
    required this.checked,
    this.price,
    this.schedule,
    this.duration,
    this.group,
    this.age,
    this.language,
    this.bookingLabel,
    this.bookingUrl,
    this.inquiryEmail,
    this.note = '',
    this.days = const [],
    this.starts = const [],
  });
  final String id;
  final String name;
  final String kind; // guided · self_guided · class · diy · group
  final String source;
  final String checked; // 이 투어를 확인한 날
  final String? price, schedule, duration, group, age, language;
  final String? bookingLabel, bookingUrl, inquiryEmail;
  final String note;
  final List<String> days; // 하루 코스 계산용: 이 투어가 있는 요일(mon … sun)
  final List<String> starts; // 시작 시각 "HH:MM" 목록

  factory TamraBreweryTour.fromJson(Map<String, dynamic> j) => TamraBreweryTour(
        id: j['id'] as String,
        name: j['name'] as String,
        kind: (j['kind'] ?? 'guided') as String,
        source: (j['source'] ?? '') as String,
        checked: (j['checked'] ?? '') as String,
        price: j['price'] as String?,
        schedule: j['schedule'] as String?,
        duration: j['duration'] as String?,
        group: j['group'] as String?,
        age: j['age'] as String?,
        language: j['language'] as String?,
        bookingLabel: j['booking_label'] as String?,
        bookingUrl: j['booking_url'] as String?,
        inquiryEmail: j['inquiry_email'] as String?,
        note: (j['note'] ?? '') as String,
        days: [for (final d in (j['days'] as List? ?? const [])) d as String],
        starts: [for (final d in (j['starts'] as List? ?? const [])) d as String],
      );
}

/// 서버가 DB 관광지에서 거리순으로 붙여 준 근처 한 곳(nearby_auto). distanceKm 는 직선 거리이고,
/// approx 가 true 면 양조장 좌표가 대략이라 거리도 대략입니다.
class TamraBreweryAutoNear {
  const TamraBreweryAutoNear({required this.spotId, required this.name, this.category = '', this.address = '', required this.distanceKm, this.approx = false});
  final int spotId;
  final String name, category, address;
  final double distanceKm;
  final bool approx;

  factory TamraBreweryAutoNear.fromJson(Map<String, dynamic> j) => TamraBreweryAutoNear(
        spotId: (j['spot_id'] as num).toInt(),
        name: j['name'] as String,
        category: (j['category'] ?? '') as String,
        address: (j['address'] ?? '') as String,
        distanceKm: (j['distance_km'] as num).toDouble(),
        approx: j['approx'] == true,
      );
}

/// 서버(GET /tamra/breweries)의 술 빚는 곳 한 곳. docs/api.md · api/schemas.py 의 TamraBrewery 와 같습니다.
/// 양조장 자료는 한국어로만 적혀 있습니다(세 언어 글이 아님).
class TamraBrewery {
  const TamraBrewery({
    required this.id,
    required this.name,
    required this.kind,
    required this.area,
    required this.address,
    required this.tel,
    required this.status,
    required this.course,
    required this.highlightName,
    required this.highlightNote,
    required this.summary,
    required this.tour,
    required this.tasting,
    required this.buy,
    required this.hours,
    this.nearbySpots = const [],
    this.nearbyFood = const [],
    this.sources = const [],
    this.tours = const [],
    this.openDays = const [],
    this.nearbyAuto = const [],
  });

  final String id;
  final String name;
  final String kind; // traditional · soju · beer · fruit · wine
  final String area;
  final String address; // 비공개 곳은 빈 글
  final String tel;
  final String status; // open · check · private
  final String course; // seolmundae · yeongdeung · jacheongbi
  final String highlightName; // 썸네일에 크게 보이는 대표 상품
  final String highlightNote;
  final String summary;
  final TamraBreweryFact tour;
  final TamraBreweryFact tasting;
  final TamraBreweryFact buy;
  final String hours;
  final List<TamraBreweryNear> nearbySpots;
  final List<TamraBreweryNear> nearbyFood;
  final List<TamraBreweryLink> sources;
  final List<TamraBreweryTour> tours; // 투어 · 체험 상세(없으면 빈 목록)
  final List<String> openDays; // 하루 코스 계산용: 여는 요일(mon … sun). 비면 코스를 짤 수 없음
  final List<TamraBreweryAutoNear> nearbyAuto; // DB 관광지를 거리순으로 붙인 근처 목록(없으면 빈 목록)

  factory TamraBrewery.fromJson(Map<String, dynamic> j) {
    final highlight = j['highlight'] as Map<String, dynamic>;
    List<T> list<T>(Object? v, T Function(Map<String, dynamic>) make) =>
        v is List ? [for (final e in v) make(e as Map<String, dynamic>)] : <T>[];
    return TamraBrewery(
      id: j['id'] as String,
      name: j['name'] as String,
      kind: j['kind'] as String,
      area: (j['area'] ?? '') as String,
      address: (j['address'] ?? '') as String,
      tel: (j['tel'] ?? '') as String,
      status: j['status'] as String,
      course: j['course'] as String,
      highlightName: highlight['name'] as String,
      highlightNote: (highlight['note'] ?? '') as String,
      summary: (j['summary'] ?? '') as String,
      tour: TamraBreweryFact.fromJson(j['tour'] as Map<String, dynamic>),
      tasting: TamraBreweryFact.fromJson(j['tasting'] as Map<String, dynamic>),
      buy: TamraBreweryFact.fromJson(j['buy'] as Map<String, dynamic>),
      hours: (j['hours'] ?? '') as String,
      nearbySpots: list(j['nearby_spots'], TamraBreweryNear.fromJson),
      nearbyFood: list(j['nearby_food'], TamraBreweryNear.fromJson),
      sources: list(j['sources'], TamraBreweryLink.fromJson),
      tours: list(j['tours'], TamraBreweryTour.fromJson),
      openDays: [for (final d in (j['open_days'] as List? ?? const [])) d as String],
      nearbyAuto: list(j['nearby_auto'], TamraBreweryAutoNear.fromJson),
    );
  }
}

/// 하루 코스의 한 칸(GET /tamra/breweries/{id}/course). 시각은 서버가 계산한 추정값입니다.
class TamraCourseStep {
  const TamraCourseStep({required this.kind, required this.start, required this.end, required this.name, this.note = '', this.travelMin});
  final String kind; // spot · meal · tour · taproom
  final String start, end; // "HH:MM"
  final String name;
  final String note;
  final int? travelMin;

  factory TamraCourseStep.fromJson(Map<String, dynamic> j) => TamraCourseStep(
        kind: j['kind'] as String,
        start: j['start'] as String,
        end: j['end'] as String,
        name: j['name'] as String,
        note: (j['note'] ?? '') as String,
        travelMin: (j['travel_min'] as num?)?.toInt(),
      );
}

class TamraDayCourse {
  const TamraDayCourse({required this.steps, required this.omitted});
  final List<TamraCourseStep> steps;
  final List<({String name, String reason})> omitted; // 코스에 넣지 못한 곳과 이유

  factory TamraDayCourse.fromJson(Map<String, dynamic> j) => TamraDayCourse(
        steps: [for (final e in (j['steps'] as List? ?? const [])) TamraCourseStep.fromJson(e as Map<String, dynamic>)],
        omitted: [for (final e in (j['omitted'] as List? ?? const [])) (name: (e as Map)['name'] as String, reason: e['reason'] as String)],
      );
}

class TamraBreweryList {
  const TamraBreweryList({required this.checked, required this.notice, required this.breweries});
  final String checked; // 자료를 확인한 날
  final String notice;
  final List<TamraBrewery> breweries;

  factory TamraBreweryList.fromJson(Map<String, dynamic> j) => TamraBreweryList(
        checked: (j['checked'] ?? '') as String,
        notice: (j['notice'] ?? '') as String,
        breweries: [for (final e in j['breweries'] as List) TamraBrewery.fromJson(e as Map<String, dynamic>)],
      );
}

/// "내 탐라 리스트"에 담는 한 줄. 서버가 꺼져도 리스트가 보이도록 이름 · 위치까지 기기에 저장합니다.
class TamraSaved {
  const TamraSaved({required this.id, required this.category, required this.course, required this.name, this.location});
  final String id;
  final String category;
  final String course;
  final TamraName name;
  final TamraLocation? location;

  factory TamraSaved.of(TamraItem item) =>
      TamraSaved(id: item.id, category: item.category, course: item.course, name: item.name, location: item.location);

  factory TamraSaved.fromJson(Map<String, dynamic> j) => TamraSaved(
        id: j['id'] as String,
        category: (j['category'] ?? '') as String,
        course: (j['course'] ?? '') as String,
        name: TamraName.fromJson(j['name'] as Map<String, dynamic>),
        location: j['location'] == null ? null : TamraLocation.fromJson(j['location'] as Map<String, dynamic>),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category,
        'course': course,
        'name': name.toJson(),
        'location': location?.toJson(),
      };
}

// ---- AI 신탁 플래너(POST /tamra/oracle) 응답 — docs/api.md 와 같은 모양 ----

/// 시간표의 한 칸. kind 는 서버가 정합니다(전통주 · 음식 = core, 장소 = light).
class TamraOracleSlot {
  const TamraOracleSlot({
    required this.time,
    required this.kind,
    required this.itemId,
    required this.title,
    required this.reason,
    this.pairing,
    this.buyOnly = false,
  });
  final String time;
  final String kind;
  final String itemId;
  final String title;
  final String reason;

  /// 음식 칸: 메뉴 사전이 짝지은 전통주 id (STEP 4 결과에만).
  final String? pairing;

  /// 전통주 칸: 운전하는 날이라 시음 대신 구매 · 택배 (STEP 4 결과에만).
  final bool buyOnly;

  bool get core => kind == 'core';

  factory TamraOracleSlot.fromJson(Map<String, dynamic> j) => TamraOracleSlot(
        time: (j['time'] ?? '') as String,
        kind: (j['kind'] ?? 'light') as String,
        itemId: j['item_id'] as String,
        title: (j['title'] ?? '') as String,
        reason: (j['reason'] ?? '') as String,
        pairing: j['pairing'] as String?,
        buyOnly: j['buy_only'] == true,
      );
}

/// 하루. tasting 이면 그날은 술 시음이 있어 대중교통 · 택시로 움직입니다.
class TamraOracleDay {
  const TamraOracleDay({required this.day, required this.tasting, required this.slots});
  final int day;
  final bool tasting;
  final List<TamraOracleSlot> slots;

  factory TamraOracleDay.fromJson(Map<String, dynamic> j) => TamraOracleDay(
        day: (j['day'] ?? 1) as int,
        tasting: j['tasting'] == true,
        slots: [for (final s in (j['slots'] ?? const []) as List) TamraOracleSlot.fromJson(s as Map<String, dynamic>)],
      );
}

/// 일정에 든 전통주 하나에 붙는 운전자용 논알코올 대안.
class TamraSober {
  const TamraSober({required this.itemId, required this.text});
  final String itemId;
  final String text;

  factory TamraSober.fromJson(Map<String, dynamic> j) =>
      TamraSober(itemId: j['item_id'] as String, text: (j['text'] ?? '') as String);
}

class TamraOracle {
  const TamraOracle({
    required this.mode,
    required this.course,
    required this.oracle,
    required this.days,
    required this.sober,
    required this.items,
    required this.skipped,
    this.type,
    this.message = '',
    this.quickReplies = const [],
    this.assumptions = const [],
    this.overrides = const [],
    this.applied = const [],
    this.debug,
  });
  final String mode; // ai · rule · mock(가상 모드)
  final String course;
  final String oracle;
  final List<TamraOracleDay> days;
  final List<TamraSober> sober;
  final List<TamraItem> items;
  final List<String> skipped;

  // ---- STEP 4 문장이 있을 때만(POST /tamra/oracle-chat). 그 밖에는 type 이 null ----
  /// plan(코스) · question(되묻기) · redirect(주제 밖) · not_found(맞는 곳 없음). plan 이 아니면 일정은 STEP 1~3 규칙 결과.
  final String? type;
  final String message; // 신탁의 말 · 되묻는 질문 · 안내(사이트 언어)
  final List<String> quickReplies; // 되묻기의 빠른 답
  final List<String> assumptions; // "이렇게 가정했어요"
  final List<String> overrides; // STEP 1~3 과 달라 문장을 따른 곳
  final List<String> applied; // "이렇게 반영했어요" 조각
  final Map<String, dynamic>? debug; // 서버가 ORACLE_CHAT_DEBUG 일 때만(개발용)

  bool get byRule => mode == 'rule';
  bool get mock => mode == 'mock';

  /// 입력창 바로 아래에 보여 줄 안내인가(되묻기 · 주제 밖).
  bool get asksBack => type == 'question' || type == 'redirect';

  /// id → 항목 표(칸의 ☆ 담기 · 지도 주소에 씀).
  Map<String, TamraItem> get itemIndex => {for (final i in items) i.id: i};

  factory TamraOracle.fromJson(Map<String, dynamic> j) => TamraOracle(
        mode: (j['mode'] ?? 'rule') as String,
        course: (j['course'] ?? '') as String,
        oracle: (j['oracle'] ?? '') as String,
        days: [for (final d in (j['days'] ?? const []) as List) TamraOracleDay.fromJson(d as Map<String, dynamic>)],
        sober: [for (final s in (j['sober'] ?? const []) as List) TamraSober.fromJson(s as Map<String, dynamic>)],
        items: [for (final i in (j['items'] ?? const []) as List) TamraItem.fromJson(i as Map<String, dynamic>)],
        skipped: _strings(j['skipped']),
        type: j['type'] as String?,
        message: (j['message'] ?? '') as String,
        quickReplies: _strings(j['quick_replies']),
        assumptions: _strings(j['assumptions']),
        overrides: _strings(j['overrides']),
        applied: _strings(j['applied']),
        debug: j['debug'] as Map<String, dynamic>?,
      );
}

/// GET /tamra/ai-quota — 오늘 무료 AI 이용 현황(신탁 · 메뉴판 읽기 합산).
class AiQuota {
  const AiQuota({required this.limit, required this.used, required this.remaining});

  final int limit;
  final int used;
  final int remaining;

  factory AiQuota.fromJson(Map<String, dynamic> json) => AiQuota(
        limit: (json['limit'] as num?)?.toInt() ?? 0,
        used: (json['used'] as num?)?.toInt() ?? 0,
        remaining: (json['remaining'] as num?)?.toInt() ?? 0,
      );
}

// ---- 메뉴판 사진 읽기 (POST /tamra/menu-decode) ----

/// 메뉴 사전의 메뉴 하나. docs/api.md 의 MenuEntry.
class TamraMenuEntry {
  const TamraMenuEntry({required this.id, required this.name, required this.summary, this.tamraId});
  final String id;
  final TamraName name;
  final TamraName summary;
  final String? tamraId; // 같은 음식의 아카이브 항목 id

  factory TamraMenuEntry.fromJson(Map<String, dynamic> j) => TamraMenuEntry(
        id: j['id'] as String,
        name: TamraName.fromJson(j['name'] as Map<String, dynamic>),
        summary: TamraName.fromJson(j['summary'] as Map<String, dynamic>),
        tamraId: j['tamra_id'] as String?,
      );
}

/// 메뉴판의 한 줄과 사전 비교 결과. status: matched(성공) · confirm(확인 필요) · unknown(실패).
class TamraMenuLine {
  const TamraMenuLine({
    required this.original,
    required this.status,
    this.price,
    this.menu,
    this.candidates = const [],
  });
  final String original; // 메뉴판에 적힌 이름 그대로
  final String? price;
  final String status;
  final TamraMenuEntry? menu; // matched 일 때만
  final List<TamraMenuEntry> candidates; // confirm 일 때 후보(최대 3)

  factory TamraMenuLine.fromJson(Map<String, dynamic> j) => TamraMenuLine(
        original: j['original'] as String,
        price: j['price'] as String?,
        status: j['status'] as String,
        menu: j['menu'] == null ? null : TamraMenuEntry.fromJson(j['menu'] as Map<String, dynamic>),
        candidates: [for (final c in (j['candidates'] as List? ?? const [])) TamraMenuEntry.fromJson(c as Map<String, dynamic>)],
      );
}

class TamraMenuResult {
  const TamraMenuResult({required this.mode, required this.kind, required this.items});
  final String mode; // ai · mock
  final String kind; // menu(메뉴판) · food(음식 사진)
  final List<TamraMenuLine> items;

  factory TamraMenuResult.fromJson(Map<String, dynamic> j) => TamraMenuResult(
        mode: (j['mode'] ?? 'ai') as String,
        kind: j['kind'] as String,
        items: [for (final i in (j['items'] as List? ?? const [])) TamraMenuLine.fromJson(i as Map<String, dynamic>)],
      );
}
