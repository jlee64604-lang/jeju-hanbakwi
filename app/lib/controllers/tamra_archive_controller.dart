import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../models/tamra.dart';
import '../tamra/tamra_planner.dart' as planner;
import 'safe_notifier.dart';

enum ArchiveStatus { loading, done, error }

/// 탐라 아카이브: 서버(GET /tamra/items)에서 받아 분류 · 코스 · 날씨로 거릅니다.
/// 술 빚는 곳(GET /tamra/breweries)은 따로 받아 분류 · 코스로만 거릅니다(양조장은 어느 날씨에도 방문 가능).
class TamraArchiveController extends ChangeNotifier with SafeNotifier {
  TamraArchiveController({required this.api});

  final ApiClient api;

  String category = ''; // '' 전체 · maker · myth · food · place
  String sub = ''; // 양조장의 하위: '' · spirit · winery · brewery
  String course = '';
  String weather = '';
  ArchiveStatus status = ArchiveStatus.loading;
  List<TamraItem> items = [];
  String notice = '';
  String error = '';

  /// "함께 보기"는 지금 걸러진 목록 밖의 항목도 이름을 알아야 해서 전체 목록을 id → 항목 표로 둡니다.
  Map<String, TamraItem> index = {};

  // 술 빚는 곳. 샘플 목록과 따로 받아서, 한쪽이 실패해도 다른 쪽은 보입니다.
  ArchiveStatus breweryStatus = ArchiveStatus.loading;
  List<TamraBrewery> breweries = [];
  String breweryChecked = '';
  String breweryNotice = '';
  String breweryError = '';

  int _seq = 0;

  // "더보기": 샘플 카드와 술 빚는 곳을 각각 [planner.archivePage] 건씩 보여 줍니다. 필터를 바꾸면 처음 6건부터.
  int _shownItems = planner.archivePage;
  int _shownBreweries = planner.archivePage;

  bool get hasGuide => items.any((i) => i.guide.isNotEmpty);

  ({String? fetchCategory, bool showMakers, String makerGroup}) get view => planner.archiveView(category, sub);

  /// 술 빚는 곳 묶음을 보일 분류인지. 신화 · 음식 · 장소처럼 술과 무관하면 숨깁니다.
  bool get showsBreweries => view.showMakers;

  /// 지금 분류 · 코스에 보여 줄 술 빚는 곳.
  List<TamraBrewery> get shownBreweries =>
      showsBreweries ? planner.breweriesFor(breweries, view.makerGroup, course) : const [];

  /// 화면에 보여 줄 샘플 카드(처음 6건, 더보기를 누를 때마다 6건씩 늘어남).
  List<TamraItem> get visibleItems => planner.pageOf(items, _shownItems).items;
  bool get hasMoreItems => planner.pageOf(items, _shownItems).hasMore;

  /// 화면에 보여 줄 술 빚는 곳(같은 방식).
  List<TamraBrewery> get visibleBreweries => planner.pageOf(shownBreweries, _shownBreweries).items;
  bool get hasMoreBreweries => planner.pageOf(shownBreweries, _shownBreweries).hasMore;

  void showMoreItems() {
    _shownItems += planner.archivePage;
    notifyListeners();
  }

  void showMoreBreweries() {
    _shownBreweries += planner.archivePage;
    notifyListeners();
  }

  Future<void> loadBreweries() async {
    breweryStatus = ArchiveStatus.loading;
    notifyListeners();
    try {
      final body = await api.getTamraBreweries();
      if (isDisposed) return;
      breweries = body.breweries;
      breweryChecked = body.checked;
      breweryNotice = body.notice;
      breweryError = '';
      breweryStatus = ArchiveStatus.done;
    } on ApiException catch (e) {
      if (isDisposed) return;
      breweries = [];
      breweryError = e.message;
      breweryStatus = ArchiveStatus.error;
    }
    notifyListeners();
  }

  Future<void> load() async {
    final seq = ++_seq; // 필터를 빨리 바꿀 때 늦게 온 앞 요청의 답은 버립니다.
    _shownItems = _shownBreweries = planner.archivePage; // 필터를 바꾸면 처음 6건부터
    status = ArchiveStatus.loading;
    notifyListeners();
    final fetchCategory = view.fetchCategory;
    if (fetchCategory == null) {
      // 와인 · 맥주 하위에는 샘플이 없어서 서버를 부르지 않고, 양조장 카드만 보입니다.
      items = [];
      error = '';
      status = ArchiveStatus.done;
      notifyListeners();
      return;
    }
    try {
      final body = await api.getTamraItems(category: fetchCategory, course: course, weather: weather);
      final filtered = fetchCategory.isNotEmpty || course.isNotEmpty || weather.isNotEmpty;
      if (!filtered) {
        index = {for (final i in body.items) i.id: i};
      } else if (index.isEmpty) {
        final all = await api.getTamraItems();
        index = {for (final i in all.items) i.id: i};
      }
      if (isDisposed || seq != _seq) return;
      items = body.items;
      notice = body.notice;
      error = '';
      status = ArchiveStatus.done;
    } on ApiException catch (e) {
      if (isDisposed || seq != _seq) return;
      items = [];
      error = e.message;
      status = ArchiveStatus.error;
    }
    notifyListeners();
  }

  Future<void> setCategory(String value) {
    category = value;
    sub = ''; // 큰 분류를 바꾸면 하위는 "전체"로
    return load();
  }

  Future<void> setSub(String value) {
    sub = value;
    return load();
  }

  Future<void> setCourse(String value) {
    course = value;
    return load();
  }

  Future<void> setWeather(String value) {
    weather = value;
    return load();
  }

  /// 함께 보기의 항목으로 갈 때: 지금 목록에 없으면 필터를 풀고 다시 받습니다.
  /// 목록에 있어도 아직 "더보기"로 펼치지 않은 카드면 그 카드까지 펼칩니다.
  Future<void> reveal(String id) async {
    if (!items.any((i) => i.id == id)) {
      category = '';
      sub = '';
      course = '';
      weather = '';
      await load();
    }
    final at = items.indexWhere((i) => i.id == id);
    if (at >= _shownItems) {
      _shownItems = at + 1;
      notifyListeners();
    }
  }
}
