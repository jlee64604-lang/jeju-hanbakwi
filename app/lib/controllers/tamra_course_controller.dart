import 'package:flutter/foundation.dart';

import '../models/tamra.dart';
import '../tamra/tamra_planner.dart' as planner;
import 'safe_notifier.dart';

enum CourseStatus { idle, loading, done, error }

/// 양조장 상세의 하루 코스 상자 상태. 요일 · 투어 · 시각을 고르고 서버가 짠 시간표를 받습니다(계산은 서버).
class TamraCourseController extends ChangeNotifier with SafeNotifier {
  TamraCourseController({
    required this.brewery,
    required this.loader,
    DateTime? now,
  }) : day = planner.todayKey(now ?? DateTime.now());

  final TamraBrewery brewery;
  final Future<TamraDayCourse> Function(String id, {required String day, String? tour, String? at}) loader;

  String day;
  String tour = ''; // '' = 투어 없이 들르기
  String at = '';
  CourseStatus status = CourseStatus.idle;
  TamraDayCourse? course;

  List<TamraBreweryTour> get tours => planner.toursOnDay(brewery, day);
  TamraBreweryTour? get pickedTour => tours.where((t) => t.id == tour).firstOrNull;

  void pickDay(String d) {
    day = d;
    if (pickedTour == null) { tour = ''; at = ''; }
    _reset();
  }

  void pickTour(String id) { tour = id; at = ''; _reset(); }
  void pickAt(String v) { at = v; _reset(); }

  void _reset() { status = CourseStatus.idle; course = null; notifyListeners(); }

  Future<void> load() async {
    final starts = pickedTour?.starts ?? const <String>[];
    final useAt = at.isNotEmpty ? at : (starts.isNotEmpty ? starts.first : '');
    status = CourseStatus.loading; notifyListeners();
    try {
      final result = await loader(brewery.id, day: day, tour: tour, at: useAt);
      if (isDisposed) return;
      course = result; status = CourseStatus.done;
    } catch (_) {
      if (isDisposed) return;
      status = CourseStatus.error;
    }
    notifyListeners();
  }
}
