// TAMRA 지도에 찍는 장소(GET /tamra/board). docs/api.md · api/schemas.py 와 같은 모양입니다.

class BoardSource {
  const BoardSource({required this.label, this.url});
  final String label;
  final String? url; // 열 수 있는 주소가 없으면 null

  factory BoardSource.fromJson(Map<String, dynamic> j) => BoardSource(label: (j['label'] ?? '') as String, url: j['url'] as String?);
}

class BoardPlace {
  const BoardPlace({
    required this.id,
    required this.kind,
    required this.name,
    required this.lat,
    required this.lng,
    this.approx = false,
    this.address = '',
    this.tel,
    this.hours,
    this.status,
    this.summary = '',
    this.highlight,
    this.sources = const [],
  });
  final String id;
  final String kind; // brewery · museum · food · myth · history · citrus
  final String name;
  final double lat;
  final double lng;
  final bool approx; // 이름이 지도에 없어 도로 수준 좌표(지도에 "대략"으로 표시)
  final String address;
  final String? tel;
  final String? hours;
  final String? status; // 양조장 방문 상태(open · reservation …). 없으면 null
  final String summary;
  final String? highlight; // 대표 술 · 메뉴 이름
  final List<BoardSource> sources;

  factory BoardPlace.fromJson(Map<String, dynamic> j) {
    final loc = j['location'] as Map<String, dynamic>;
    final hl = j['highlight'];
    return BoardPlace(
      id: j['id'] as String,
      kind: (j['kind'] ?? '') as String,
      name: (j['name'] ?? '') as String,
      lat: (loc['lat'] as num).toDouble(),
      lng: (loc['lng'] as num).toDouble(),
      approx: loc['precision'] == 'approx',
      address: (j['address'] ?? '') as String,
      tel: j['tel'] as String?,
      hours: j['hours'] as String?,
      status: j['status'] as String?,
      summary: (j['summary'] ?? '') as String,
      highlight: hl is Map ? hl['name'] as String? : null,
      sources: [for (final s in (j['sources'] as List? ?? const [])) BoardSource.fromJson(s as Map<String, dynamic>)],
    );
  }
}

class BoardList {
  const BoardList({required this.notice, required this.safety, required this.items});
  final String notice;
  final String safety; // 지도 아래에 늘 보여 줄 음주운전 금지 · 논알코올 안내
  final List<BoardPlace> items;

  factory BoardList.fromJson(Map<String, dynamic> j) => BoardList(
        notice: (j['notice'] ?? '') as String,
        safety: (j['safety'] ?? '') as String,
        items: [for (final i in (j['items'] as List? ?? const [])) BoardPlace.fromJson(i as Map<String, dynamic>)],
      );
}
