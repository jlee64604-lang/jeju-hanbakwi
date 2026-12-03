import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/tamra.dart';
import '../tamra/tamra_content.dart';
import '../tamra/tamra_planner.dart' as planner;
import '../tamra/tamra_storage.dart';
import 'safe_notifier.dart';

/// TAMRA 화면에서 서버와 상관없는 상태: 언어 · 신탁 퀴즈 답과 자유 입력 · 고른 코스 · 스탬프 · 내 탐라 리스트.
/// (신탁 결과를 서버에서 받아 오는 일은 TamraOracleController 가 맡습니다.)
/// 언어 · 스탬프 · 리스트는 기기에 저장해 앱을 다시 켜도 남습니다.
/// 저장소를 쓸 수 없어도 화면은 그대로 돌아가야 해서 읽기 · 쓰기 실패는 조용히 넘깁니다.
class TamraController extends ChangeNotifier with SafeNotifier {
  TamraController({required this.storage, TamraLang? lang}) : lang = lang ?? TamraLang.ko;

  final TamraStorage storage;

  TamraLang lang;
  String courseId = tamraCourses.first.id;
  Map<String, String?> answers = {for (final k in stepKeys) k: null};
  bool needAll = false; // 세 가지를 다 고르지 않고 결과를 누른 경우

  /// 자유 입력(STEP 4). 퀴즈로 짤 때도, 내 탐라 리스트로 짤 때도 함께 보냅니다.
  String note = '';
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

  /// 입력칸에 친 글. 입력칸이 이미 그 글을 보여 주므로 다시 그리지 않습니다.
  void setNote(String value) => note = value;

  /// 예시 칩을 눌러 자유 입력 끝에 붙입니다.
  void addChip(String chip) {
    note = planner.addNoteChip(note, chip);
    notifyListeners();
  }

  /// "신탁 받기"에 보낼 요청 본문. 세 가지를 다 고르지 않았으면 안내를 띄우고 null.
  /// [asked]: 이번 신탁에서 이미 되물은 횟수(TamraOracleController.askedFor).
  Map<String, dynamic>? oracleRequest({int asked = 0}) {
    final body = planner.oracleRequest(answers, note, lang, asked: asked);
    needAll = body == null;
    notifyListeners();
    return body;
  }

  /// "내 탐라 리스트로 코스 짜기"에 보낼 요청 본문. 리스트가 비었으면 null.
  Map<String, dynamic>? listRequest() => planner.listRequest(myList, note, lang);

  void resetOracle() {
    answers = {for (final k in stepKeys) k: null};
    needAll = false;
    notifyListeners();
  }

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
