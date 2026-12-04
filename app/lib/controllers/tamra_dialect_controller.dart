import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../models/dialect.dart';
import '../tamra/tamra_planner.dart' as planner;
import 'safe_notifier.dart';

enum DialectStatus { loading, done, error }

/// 제주어 사전: 서버(GET /tamra/dialect)에서 한 번 받아 분류 · 검색어로 거릅니다(거르기는 서버를 다시 부르지 않음).
class TamraDialectController extends ChangeNotifier with SafeNotifier {
  TamraDialectController({required this.api});

  final ApiClient api;

  DialectStatus status = DialectStatus.loading;
  List<DialectEntry> items = [];
  String notice = '';
  String error = '';
  String group = ''; // '' 이면 전체
  String query = '';

  List<String> get groups => planner.dialectGroups(items);
  List<DialectEntry> get shown => planner.filterDialect(items, group, query);

  Future<void> load() async {
    status = DialectStatus.loading;
    notifyListeners();
    try {
      final body = await api.getTamraDialect();
      if (isDisposed) return;
      items = body.items;
      notice = body.notice;
      error = '';
      status = DialectStatus.done;
    } on ApiException catch (e) {
      if (isDisposed) return;
      items = [];
      error = e.message;
      status = DialectStatus.error;
    }
    notifyListeners();
  }

  void setGroup(String value) {
    group = value;
    notifyListeners();
  }

  void setQuery(String value) {
    query = value;
    notifyListeners();
  }
}
