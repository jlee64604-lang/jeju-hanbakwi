import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../models/tamra.dart';
import 'safe_notifier.dart';

enum ArchiveStatus { loading, done, error }

/// 탐라 아카이브: 서버(GET /tamra/items)에서 받아 분류 · 코스 · 날씨로 거릅니다.
class TamraArchiveController extends ChangeNotifier with SafeNotifier {
  TamraArchiveController({required this.api});

  final ApiClient api;

  String category = '';
  String course = '';
  String weather = '';
  ArchiveStatus status = ArchiveStatus.loading;
  List<TamraItem> items = [];
  String notice = '';
  String error = '';

  /// "함께 보기"는 지금 걸러진 목록 밖의 항목도 이름을 알아야 해서 전체 목록을 id → 항목 표로 둡니다.
  Map<String, TamraItem> index = {};

  int _seq = 0;

  bool get hasGuide => items.any((i) => i.guide.isNotEmpty);

  Future<void> load() async {
    final seq = ++_seq; // 필터를 빨리 바꿀 때 늦게 온 앞 요청의 답은 버립니다.
    status = ArchiveStatus.loading;
    notifyListeners();
    try {
      final body = await api.getTamraItems(category: category, course: course, weather: weather);
      final filtered = category.isNotEmpty || course.isNotEmpty || weather.isNotEmpty;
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
  Future<void> reveal(String id) async {
    if (items.any((i) => i.id == id)) return;
    category = '';
    course = '';
    weather = '';
    await load();
  }
}
