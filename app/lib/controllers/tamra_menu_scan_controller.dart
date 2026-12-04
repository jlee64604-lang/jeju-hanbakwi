import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../models/tamra.dart';
import '../tamra/tamra_planner.dart' as planner;
import 'safe_notifier.dart';

enum ScanStatus { idle, loading, done, error }

/// 메뉴디코더의 "메뉴판 찍기" 한 건의 상태(POST /tamra/menu-decode).
/// 사진을 줄이고 base64 로 바꾸는 일은 화면(image_picker)이 하고, 여기서는 서버에 보내고 결과를 다룹니다.
class TamraMenuScanController extends ChangeNotifier with SafeNotifier {
  TamraMenuScanController({required this.api, this.onFinished});

  final ApiClient api;

  /// 요청이 끝날 때마다(성공 · 실패 모두) 부릅니다. 남은 무료 횟수를 다시 받는 데 씁니다.
  final VoidCallback? onFinished;

  ScanStatus status = ScanStatus.idle;
  String kind = ''; // menu · food
  String mode = ''; // ai · mock
  List<TamraMenuLine> items = [];
  planner.AiBlock? block; // AI 이용 규칙으로 막힌 까닭(로그인 · 횟수 · 분당 제한 · 봇 확인)
  planner.ScanError? failure; // 그 밖의 오류 갈래
  int wait = 0;
  String? _last; // "다시 시도"가 같은 사진을 다시 보내도록
  int _seq = 0;

  ({int matched, int confirm, int unknown}) get counts => planner.scanCounts(items);

  String _lastType = 'image/jpeg';

  /// 고른 사진의 바이트를 보냅니다. 사진이 아니거나(badPhoto) 4MB 를 넘으면(tooLarge) 서버를 부르지 않습니다.
  Future<void> scanBytes(Uint8List bytes) {
    final type = planner.mediaTypeOf(bytes);
    if (type == null) return _fail(planner.ScanError.badPhoto);
    if (bytes.length > planner.photoMaxBytes) return _fail(planner.ScanError.tooLarge);
    return scan(base64Encode(bytes), mediaType: type);
  }

  Future<void> _fail(planner.ScanError error) async {
    _seq++;
    _last = null;
    items = [];
    block = null;
    failure = error;
    status = ScanStatus.error;
    notifyListeners();
  }

  Future<void> scan(String imageBase64, {String mediaType = 'image/jpeg'}) async {
    final seq = ++_seq; // 버튼을 빨리 두 번 누르면 늦게 온 앞 요청의 답은 버립니다.
    _last = imageBase64;
    _lastType = mediaType;
    status = ScanStatus.loading;
    block = null;
    failure = null;
    notifyListeners();
    try {
      final result = await api.postTamraMenuDecode(imageBase64, mediaType: mediaType);
      if (isDisposed || seq != _seq) return;
      kind = result.kind;
      mode = result.mode;
      items = result.items;
      status = ScanStatus.done;
    } on ApiException catch (e) {
      if (isDisposed || seq != _seq) return;
      items = [];
      block = planner.aiBlockOf(e.statusCode, e.code);
      failure = block == null ? planner.scanErrorOf(e.statusCode) : null;
      wait = planner.waitSeconds(e.retryAfter);
      status = ScanStatus.error;
    }
    notifyListeners();
    onFinished?.call();
  }

  Future<void> retry() => _last == null ? Future.value() : scan(_last!, mediaType: _lastType);

  /// "혹시 ○○인가요?" 에서 후보를 고름.
  void choose(int index, String menuId) {
    items = planner.chooseCandidate(items, index, menuId);
    notifyListeners();
  }

  /// "아니에요".
  void reject(int index) {
    items = planner.rejectCandidates(items, index);
    notifyListeners();
  }

  /// 결과를 지웁니다("다시 찍기"). 오가는 요청의 답도 버립니다.
  void clear() {
    _seq++;
    _last = null;
    status = ScanStatus.idle;
    items = [];
    block = null;
    failure = null;
    notifyListeners();
  }
}
