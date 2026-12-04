import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../auth/auth_service.dart';
import '../models/tamra_board.dart';
import '../tamra/tamra_map.dart' as m;
import 'safe_notifier.dart';

enum MapStatus { idle, loading, done, error }

/// TAMRA 3D 지도의 상태: 장소(GET /tamra/board) · 종류 거르기 · 고른 장소 · 내 다녀온 곳(로그인한 사람만).
/// 지도를 그리는 일은 웹뷰가 맡고, 여기서는 데이터와 저장만 합니다. 서버가 꺼져 있어도 화면이 죽지 않습니다.
class TamraMapController extends ChangeNotifier with SafeNotifier {
  TamraMapController({required this.api, required this.auth}) {
    auth.addListener(loadVisits);
  }

  final ApiClient api;
  final AuthService auth;

  MapStatus status = MapStatus.idle;
  List<BoardPlace> places = [];
  String safety = '';
  String kind = ''; // '' 이면 전체
  String selected = ''; // 고른 장소 id, 없으면 ''
  Set<String> visited = {};
  bool saveError = false; // 마지막 저장이 서버에서 거절됐음
  String _visitsFor = ''; // 어느 로그인 상태로 visited 를 받았는지(같으면 다시 받지 않음)
  int _seq = 0;

  bool get loggedIn => auth.loggedIn;
  List<String> get kinds => m.kindsPresent(places);
  List<BoardPlace> get shown => m.filterByKind(places, kind);
  int get visitedCount => m.visitedCount(places, visited);
  BoardPlace? get selectedPlace {
    for (final p in places) {
      if (p.id == selected) return p;
    }
    return null;
  }

  /// 지도를 처음 열 때 부릅니다. 이미 받았거나 받는 중이면 다시 받지 않고, 실패했으면 다시 시도합니다.
  Future<void> ensureLoaded() async {
    if (status == MapStatus.done || status == MapStatus.loading) return;
    await load();
  }

  Future<void> load() async {
    status = MapStatus.loading;
    notifyListeners();
    try {
      final r = await api.getTamraBoard();
      if (isDisposed) return;
      places = r.items;
      safety = r.safety;
      status = MapStatus.done;
    } on ApiException {
      if (isDisposed) return;
      status = MapStatus.error;
    }
    notifyListeners();
    await loadVisits();
  }

  /// 내 다녀온 곳을 받습니다. 로그아웃하면 비웁니다. 못 받아도 지도는 그대로 보입니다.
  Future<void> loadVisits() async {
    final seq = ++_seq; // 로그인 · 로그아웃이 겹치면 마지막 답만 씁니다.
    if (!auth.loggedIn) {
      visited = {};
      _visitsFor = '';
      saveError = false;
      notifyListeners();
      return;
    }
    final who = auth.accessToken ?? '';
    if (_visitsFor.isNotEmpty && _visitsFor == who) return;
    try {
      final ids = await api.getMyTamraVisits();
      if (isDisposed || seq != _seq) return;
      visited = ids;
      _visitsFor = who;
    } on ApiException {
      return; // 표시만 비어 보입니다.
    }
    notifyListeners();
  }

  void setKind(String value) {
    kind = value;
    if (selected.isNotEmpty && !shown.any((p) => p.id == selected)) selected = '';
    notifyListeners();
  }

  void select(String id) {
    selected = id;
    notifyListeners();
  }

  void clearSelected() {
    if (selected.isEmpty) return;
    selected = '';
    notifyListeners();
  }

  /// "다녀왔어요" 표시 켜기/끄기. 로그인 전에는 아무것도 하지 않습니다.
  /// 바로 보이게 먼저 바꾸고, 서버가 거절하면 되돌리고 [saveError] 를 켭니다.
  Future<void> toggleVisit(String id) async {
    if (!auth.loggedIn) return;
    saveError = false;
    final was = visited.contains(id);
    visited = m.toggled(visited, id);
    notifyListeners();
    try {
      was ? await api.unmarkTamraVisit(id) : await api.markTamraVisit(id);
    } on ApiException {
      if (isDisposed) return;
      visited = m.toggled(visited, id);
      saveError = true;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    auth.removeListener(loadVisits);
    super.dispose();
  }
}
