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
  const TamraOracleSlot({required this.time, required this.kind, required this.itemId, required this.title, required this.reason});
  final String time;
  final String kind;
  final String itemId;
  final String title;
  final String reason;

  bool get core => kind == 'core';

  factory TamraOracleSlot.fromJson(Map<String, dynamic> j) => TamraOracleSlot(
        time: (j['time'] ?? '') as String,
        kind: (j['kind'] ?? 'light') as String,
        itemId: j['item_id'] as String,
        title: (j['title'] ?? '') as String,
        reason: (j['reason'] ?? '') as String,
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
  });
  final String mode; // ai · rule
  final String course;
  final String oracle;
  final List<TamraOracleDay> days;
  final List<TamraSober> sober;
  final List<TamraItem> items;
  final List<String> skipped;

  bool get byRule => mode == 'rule';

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
      );
}

/// 메뉴판 사진 읽기 결과(POST /tamra/menu-decode). [mock] 이면 가상 모드(AI 를 부르지 않은 샘플 메뉴).
class MenuDecodeResult {
  const MenuDecodeResult({required this.mock, required this.items});
  final bool mock;
  final List<MenuLine> items;

  factory MenuDecodeResult.fromJson(Map<String, dynamic> j) => MenuDecodeResult(
        mock: j['mode'] == 'mock',
        items: [for (final e in (j['items'] ?? const []) as List) MenuLine.fromJson(e as Map<String, dynamic>)],
      );
}

/// 메뉴판의 한 줄. 이름 · 가격은 메뉴판에 적힌 그대로(가격이 없으면 null).
class MenuLine {
  const MenuLine({required this.original, this.price});
  final String original;
  final String? price;

  factory MenuLine.fromJson(Map<String, dynamic> j) => MenuLine(original: (j['original'] ?? '') as String, price: j['price'] as String?);
}
