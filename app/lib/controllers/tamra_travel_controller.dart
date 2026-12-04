import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../models/dialect.dart';
import '../tamra/tamra_planner.dart' as planner;
import 'safe_notifier.dart';

enum TravelStatus { idle, loading, done, error }

/// 여행 제주어 팝업: 처음 열 때 서버(GET /tamra/dialect/travel)에서 한 번 받고, 분류로 거릅니다.
class TamraTravelController extends ChangeNotifier with SafeNotifier {
  TamraTravelController({required this.api});

  final ApiClient api;

  TravelStatus status = TravelStatus.idle;
  List<TravelPhrase> items = [];
  String notice = '';
  String error = '';
  String category = ''; // '' 이면 전체

  List<String> get categories => planner.travelCategories(items);
  List<TravelPhrase> get shown => planner.filterTravel(items, category);

  /// 팝업을 열 때 부릅니다. 이미 받았으면 다시 받지 않고, 실패했으면 다시 시도합니다.
  Future<void> ensureLoaded() async {
    if (status == TravelStatus.done || status == TravelStatus.loading) return;
    await load();
  }

  Future<void> load() async {
    status = TravelStatus.loading;
    notifyListeners();
    try {
      final body = await api.getTamraDialectTravel();
      if (isDisposed) return;
      items = body.items;
      notice = body.notice;
      error = '';
      status = TravelStatus.done;
    } on ApiException catch (e) {
      if (isDisposed) return;
      items = [];
      error = e.message;
      status = TravelStatus.error;
    }
    notifyListeners();
  }

  void setCategory(String value) {
    category = value;
    notifyListeners();
  }
}
