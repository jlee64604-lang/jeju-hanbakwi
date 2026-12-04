// TAMRA 지도의 순수 계산(화면 · 서버 없이 시험). 웹 public/tamra/map.js 와 같은 규칙입니다.
import '../models/tamra_board.dart';

/// 점 종류의 순서(웹 map.js 의 KINDS 와 같음).
const mapKinds = ['brewery', 'museum', 'food', 'myth', 'history', 'citrus'];

/// 종류별 색(웹 map.js 의 COLORS 와 같음). 0xRRGGBB.
const mapKindColors = {
  'brewery': 0xe6b762,
  'museum': 0xf0a04b,
  'food': 0xe57a43,
  'myth': 0xc77dab,
  'history': 0x8fd8e6,
  'citrus': 0x6fd3b8,
};

const mapKindEmoji = {'brewery': '🍶', 'museum': '🏛️', 'food': '🍜', 'myth': '🌙', 'history': '🏯', 'citrus': '🍊'};

/// 목록에 실제로 있는 종류만, [mapKinds] 순서대로.
List<String> kindsPresent(List<BoardPlace> places) {
  final have = {for (final p in places) p.kind};
  return [for (final k in mapKinds) if (have.contains(k)) k];
}

/// [kind] 가 빈 값이면 전체.
List<BoardPlace> filterByKind(List<BoardPlace> places, String kind) =>
    kind.isEmpty ? places : [for (final p in places) if (p.kind == kind) p];

/// 다녀온 곳 개수. 목록에 없는 id 는 세지 않습니다.
int visitedCount(List<BoardPlace> places, Set<String> visited) => places.where((p) => visited.contains(p.id)).length;

/// 표시했으면 지우고 아니면 더한 새 집합. 원래 집합은 바꾸지 않습니다.
Set<String> toggled(Set<String> visited, String id) => visited.contains(id) ? ({...visited}..remove(id)) : {...visited, id};

/// 앱 웹뷰가 띄울 지도 페이지 주소(웹 `public/tamra/map-embed.html`).
String tamraMapEmbedUrl(String webUrl) => '$webUrl/tamra/map-embed.html';

/// 웹 지도(전체 화면 웹 TAMRA)의 주소. 웹 빌드에서 "웹에서 열기"에 씁니다.
String tamraWebUrl(String webUrl) => '$webUrl/tamra/index.html';

/// 구글 지도에서 이 좌표를 찾는 주소.
Uri googleMapsUri(double lat, double lng) =>
    Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': '$lat,$lng'});

/// 지도 페이지(`window.tamraApply`)에 넘기는 상태. 핀을 그리는 데 필요한 값만 보냅니다.
Map<String, dynamic> mapViewState({
  required List<BoardPlace> places,
  required Set<String> visited,
  required String kind,
  required String selected,
  double padBottom = 330,
}) =>
    {
      'places': [
        for (final p in places) {'id': p.id, 'kind': p.kind, 'name': p.name, 'lat': p.lat, 'lng': p.lng, 'approx': p.approx},
      ],
      'visited': visited.toList()..sort(),
      'kind': kind,
      'selected': selected,
      'padBottom': padBottom,
    };
