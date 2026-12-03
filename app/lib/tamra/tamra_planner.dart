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

// ---- AI 신탁 플래너(POST /tamra/oracle) 요청 만들기 — 웹 planner.js 와 같은 규칙 ----

/// 서버가 받는 자유 입력 길이.
const int noteMax = 200;

/// 서버가 한 번에 받는 담은 항목 수.
const int maxListIds = 30;

/// 자유 입력을 한 줄로 다듬고 200자로 자릅니다.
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

/// 퀴즈 세 답 + 자유 입력 → 요청 본문. 셋 중 하나라도 비었으면 null(화면은 "모두 골라 주세요").
Map<String, dynamic>? oracleRequest(Map<String, String?> answers, String? note, TamraLang lang) {
  final flavor = answers['flavor'], scene = answers['scene'], pace = answers['pace'];
  if (flavor == null || scene == null || pace == null) return null;
  return {'flavor': flavor, 'scene': scene, 'pace': pace, 'note': cleanNote(note), 'lang': lang.serverKey};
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

// ---- 메뉴판 사진 읽기(POST /tamra/menu-decode) — 웹 planner.js 의 fitSize · menuErrorKey 와 같은 규칙 ----

/// 사진의 긴 변 상한(px). 앱은 image_picker 의 maxWidth · maxHeight 로 이만큼 줄입니다(Vercel 요청 크기 4.5MB 대비).
const int photoMaxSide = 1500;

/// 사진 파일 앞부분(매직 넘버)으로 종류를 알아냅니다. 서버가 받는 jpeg · png · webp 가 아니면 null.
String? imageMediaType(List<int> bytes) {
  bool hasAt(int offset, List<int> sig) {
    if (bytes.length < offset + sig.length) return false;
    for (var i = 0; i < sig.length; i++) {
      if (bytes[offset + i] != sig[i]) return false;
    }
    return true;
  }

  if (hasAt(0, [0xFF, 0xD8, 0xFF])) return 'image/jpeg';
  if (hasAt(0, [0x89, 0x50, 0x4E, 0x47])) return 'image/png';
  if (hasAt(0, [0x52, 0x49, 0x46, 0x46]) && hasAt(8, [0x57, 0x45, 0x42, 0x50])) return 'image/webp'; // RIFF....WEBP
  return null;
}

/// 메뉴판 읽기가 안 된 까닭(화면 문구를 고르는 데 씀).
enum MenuScanError { retake, tooLarge, notReady, aiDown, offline, badPhoto, noCamera }

/// 서버 응답 코드 → 까닭. null 은 서버에 닿지 못함(꺼짐 · 네트워크).
MenuScanError menuScanError(int? status) => switch (status) {
      422 => MenuScanError.retake, // 메뉴판을 다시 찍어 주세요(못 읽음 · 사진이 아님)
      413 => MenuScanError.tooLarge,
      503 => MenuScanError.notReady, // 서버에 AI 키가 없음
      502 => MenuScanError.aiDown,
      _ => MenuScanError.offline,
    };
