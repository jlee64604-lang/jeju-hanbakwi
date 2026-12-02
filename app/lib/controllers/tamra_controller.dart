import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/tamra.dart';
import '../tamra/tamra_content.dart';
import '../tamra/tamra_planner.dart' as planner;
import '../tamra/tamra_storage.dart';
import 'safe_notifier.dart';

/// TAMRA 화면에서 서버와 상관없는 상태: 언어 · 신탁 퀴즈 · 고른 코스 · 스탬프 · 내 탐라 리스트.
/// 언어 · 스탬프 · 리스트는 기기에 저장해 앱을 다시 켜도 남습니다.
/// 저장소를 쓸 수 없어도 화면은 그대로 돌아가야 해서 읽기 · 쓰기 실패는 조용히 넘깁니다.
class TamraController extends ChangeNotifier with SafeNotifier {
  TamraController({required this.storage, TamraLang? lang}) : lang = lang ?? TamraLang.ko;

  final TamraStorage storage;

  TamraLang lang;
  String courseId = tamraCourses.first.id;
  Map<String, String?> answers = {for (final k in stepKeys) k: null};
  bool showResult = false;
  bool needAll = false; // 세 가지를 다 고르지 않고 결과를 누른 경우
  Map<String, List<bool>> stamps = {};
  List<TamraSaved> myList = [];

  TamraCourse get course => courseById(courseId) ?? tamraCourses.first;

  /// 앱을 켤 때 한 번. 저장해 둔 언어 · 스탬프 · 리스트를 꺼냅니다(잘못된 값이면 버림).
  Future<void> load() async {
    final savedLang = await _read('lang');
    final savedStamps = await _read('stamps');
    final savedList = await _read('mylist');
    if (savedLang != null) lang = TamraLang.fromCode(savedLang);
    stamps = _decodeStamps(savedStamps);
    myList = _decodeList(savedList);
    notifyListeners();
  }

  void setLang(TamraLang value) {
    lang = value;
    _write('lang', value.code);
    notifyListeners();
  }

  // ---- 신탁 퀴즈 ----

  void pick(String step, String value) {
    answers = {...answers, step: value};
    needAll = false;
    notifyListeners();
  }

  /// 결과 보기. 세 가지를 다 골랐으면 true.
  bool reveal() {
    final ok = stepKeys.every((k) => answers[k] != null);
    showResult = ok;
    needAll = !ok;
    notifyListeners();
    return ok;
  }

  void resetOracle() {
    answers = {for (final k in stepKeys) k: null};
    showResult = false;
    needAll = false;
    notifyListeners();
  }

  planner.OracleResult? get oracle => showResult ? planner.oracleResult(answers) : null;

  // ---- 코스 · 스탬프 ----

  void selectCourse(String id) {
    if (courseById(id) == null) return;
    courseId = id;
    notifyListeners();
  }

  List<bool> get currentStamps => stamps[courseId] ?? const [false, false, false];

  void toggleStamp(int index) {
    final got = [...currentStamps];
    got[index] = !got[index];
    stamps = {...stamps, courseId: got};
    _write('stamps', jsonEncode(stamps));
    notifyListeners();
  }

  void resetStamps() {
    stamps = {...stamps, courseId: [false, false, false]};
    _write('stamps', jsonEncode(stamps));
    notifyListeners();
  }

  // ---- 내 탐라 리스트 ----

  bool isSaved(String id) => planner.isSaved(myList, id);

  void toggleSaved(TamraItem item) => _setList(planner.toggleSaved(myList, item));

  void remove(String id) => _setList(myList.where((x) => x.id != id).toList());

  void clearList() => _setList([]);

  void _setList(List<TamraSaved> list) {
    myList = list;
    _write('mylist', jsonEncode([for (final x in list) x.toJson()]));
    notifyListeners();
  }

  // ---- 저장소 ----

  Future<String?> _read(String key) async {
    try {
      return await storage.read(key);
    } catch (_) {
      return null;
    }
  }

  void _write(String key, String value) {
    storage.write(key, value).catchError((_) {});
  }
}

Map<String, List<bool>> _decodeStamps(String? text) {
  try {
    final json = jsonDecode(text ?? '{}') as Map<String, dynamic>;
    return {
      for (final e in json.entries)
        if (e.value is List) e.key: [for (final v in e.value as List) v == true],
    };
  } catch (_) {
    return {};
  }
}

List<TamraSaved> _decodeList(String? text) {
  try {
    final json = jsonDecode(text ?? '[]') as List;
    final list = <TamraSaved>[];
    for (final e in json) {
      try {
        list.add(TamraSaved.fromJson(e as Map<String, dynamic>));
      } catch (_) {
        // 모양이 틀린 한 줄만 버리고 나머지는 살립니다.
      }
    }
    return list;
  } catch (_) {
    return [];
  }
}
