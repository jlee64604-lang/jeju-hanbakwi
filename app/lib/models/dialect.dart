/// 제주어 사전(GET /tamra/dialect). 항목마다 열어 확인한 출처가 1개 이상 있습니다.
class DialectSource {
  const DialectSource({required this.name, required this.url});
  final String name;
  final String url;

  factory DialectSource.fromJson(Map<String, dynamic> j) =>
      DialectSource(name: (j['name'] ?? '') as String, url: (j['url'] ?? '') as String);
}

class DialectEntry {
  const DialectEntry({
    required this.id,
    required this.word,
    required this.category,
    required this.standard,
    required this.explain,
    required this.en,
    this.also = const [],
    this.sources = const [],
  });
  final String id;
  final String word; // 제주어
  final String category;
  final String standard; // 표준어 뜻(풀이일 수 있음)
  final String explain;
  final String en;
  final List<String> also; // 다른 표기
  final List<DialectSource> sources;

  factory DialectEntry.fromJson(Map<String, dynamic> j) => DialectEntry(
        id: j['id'] as String,
        word: j['word'] as String,
        category: (j['category'] ?? '') as String,
        standard: (j['standard'] ?? '') as String,
        explain: (j['explain'] ?? '') as String,
        en: (j['en'] ?? '') as String,
        also: [for (final a in (j['also'] as List? ?? const [])) a as String],
        sources: [for (final s in (j['sources'] as List? ?? const [])) DialectSource.fromJson(s as Map<String, dynamic>)],
      );
}

class DialectList {
  const DialectList({required this.notice, required this.checked, required this.items});
  final String notice;
  final String checked;
  final List<DialectEntry> items;

  factory DialectList.fromJson(Map<String, dynamic> j) => DialectList(
        notice: (j['notice'] ?? '') as String,
        checked: (j['checked'] ?? '') as String,
        items: [for (final e in j['items'] as List) DialectEntry.fromJson(e as Map<String, dynamic>)],
      );
}

/// 여행 중 써 보기 좋은 제주어(GET /tamra/dialect/travel). 서버가 출처로 확인한 것만 내보냅니다.
class TravelPhrase {
  const TravelPhrase({
    required this.id,
    required this.kind,
    required this.category,
    required this.jeju,
    required this.standard,
    required this.situation,
    required this.en,
    required this.zh,
    this.sources = const [],
  });
  final String id;
  final String kind; // sentence · word
  final String category;
  final String jeju;
  final String standard;
  final String situation; // 언제 쓰는지(한국어)
  final String en;
  final String zh; // 번체 중국어
  final List<DialectSource> sources;

  factory TravelPhrase.fromJson(Map<String, dynamic> j) => TravelPhrase(
        id: j['id'] as String,
        kind: (j['kind'] ?? 'word') as String,
        category: (j['category'] ?? '') as String,
        jeju: j['jeju'] as String,
        standard: (j['standard'] ?? '') as String,
        situation: (j['situation'] ?? '') as String,
        en: (j['en'] ?? '') as String,
        zh: (j['zh'] ?? '') as String,
        sources: [for (final s in (j['sources'] as List? ?? const [])) DialectSource.fromJson(s as Map<String, dynamic>)],
      );
}

class TravelList {
  const TravelList({required this.notice, required this.checked, required this.items});
  final String notice;
  final String checked;
  final List<TravelPhrase> items;

  factory TravelList.fromJson(Map<String, dynamic> j) => TravelList(
        notice: (j['notice'] ?? '') as String,
        checked: (j['checked'] ?? '') as String,
        items: [for (final e in j['items'] as List) TravelPhrase.fromJson(e as Map<String, dynamic>)],
      );
}

/// 제주어 글자 번역 결과(POST /tamra/dialect/translate). AI 가 추정한 것이라 늘 [aiEstimate] 가 참입니다.
class DialectTranslation {
  const DialectTranslation({
    required this.mode,
    required this.original,
    required this.standard,
    required this.en,
    required this.zh,
    required this.jeju,
    this.matched = const [],
    this.heard = '',
  });
  final String mode; // ai · mock
  final String original;
  final String standard; // 표준 한국어
  final String en;
  final String zh; // 번체 중국어
  final String jeju; // 제주어(자신 없는 낱말은 표준어 그대로)
  final List<String> matched; // 글에 나온 사전 낱말의 id
  final String heard; // 말하기 번역에서 AI 가 들은 글(글자 번역은 빈 값)

  factory DialectTranslation.fromJson(Map<String, dynamic> j) => DialectTranslation(
        mode: (j['mode'] ?? 'ai') as String,
        original: (j['original'] ?? '') as String,
        standard: (j['standard'] ?? '') as String,
        en: (j['en'] ?? '') as String,
        zh: (j['zh'] ?? '') as String,
        jeju: (j['jeju'] ?? '') as String,
        matched: [for (final m in (j['matched'] as List? ?? const [])) m as String],
        heard: (j['heard'] ?? '') as String,
      );
}
