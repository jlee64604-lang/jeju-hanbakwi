// TAMRA 화면의 계산만 모은 파일(화면 · 저장소 · 서버를 부르지 않는 순수 함수).
// 웹의 web/public/tamra/planner.js 와 같은 규칙입니다. 화면 없이 test/tamra_planner_test.dart 로 확인합니다.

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

/// 신탁 결과 한 묶음.
typedef OracleResult = ({
  TamraCourse course,
  TamraCourse flavorCourse,
  bool deep,
});

/// 신탁 결과: 고른 풍경 → 코스, 고른 풍미 → 술. 둘이 다르면 풍미 쪽 술을 함께 권합니다.
OracleResult? oracleResult(Map<String, String?> answers) {
  final course = _firstWhere(tamraCourses, (c) => c.scene == answers['scene']);
  final flavorCourse = _firstWhere(
    tamraCourses,
    (c) => c.flavor == answers['flavor'],
  );
  if (course == null || flavorCourse == null || answers['pace'] == null) {
    return null;
  }
  return (
    course: course,
    flavorCourse: flavorCourse,
    deep: answers['pace'] == 'deep',
  );
}

T? _firstWhere<T>(Iterable<T> list, bool Function(T) test) {
  for (final x in list) {
    if (test(x)) return x;
  }
  return null;
}
