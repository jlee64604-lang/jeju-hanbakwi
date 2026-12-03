import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../models/tamra.dart';
import '../tamra/tamra_planner.dart' as planner;
import 'safe_notifier.dart';

enum MenuScanStatus { idle, loading, done, error }

/// 메뉴 디코더의 📷 메뉴판 찍기 상태: 사진 → 서버(POST /tamra/menu-decode) → 메뉴 이름 · 가격.
/// 사진을 고르는 일(카메라 · 사진첩)은 화면이 하고, 여기서는 받은 사진을 보내고 결과를 들고 있습니다.
/// 사진은 보내고 나면 들고 있지 않습니다(저장하지 않음).
class MenuScanController extends ChangeNotifier with SafeNotifier {
  MenuScanController({required this.api});

  final ApiClient api;

  MenuScanStatus status = MenuScanStatus.idle;
  MenuDecodeResult? result;
  planner.MenuScanError? error;
  int _seq = 0;

  bool get busy => status == MenuScanStatus.loading;

  Future<void> decode(Uint8List bytes) async {
    final seq = ++_seq; // 연달아 찍으면 늦게 온 앞 요청의 답은 버립니다.
    status = MenuScanStatus.loading;
    result = null;
    error = null;
    notifyListeners();
    final mediaType = planner.imageMediaType(bytes);
    if (mediaType == null) return _fail(seq, planner.MenuScanError.badPhoto);
    try {
      final found = await api.postMenuDecode(image: base64Encode(bytes), mediaType: mediaType);
      if (isDisposed || seq != _seq) return;
      result = found;
      status = MenuScanStatus.done;
      notifyListeners();
    } on ApiException catch (e) {
      _fail(seq, planner.menuScanError(e.statusCode));
    }
  }

  /// 사진을 보내기 전에 안 된 경우(카메라를 쓸 수 없음 등).
  void fail(planner.MenuScanError why) => _fail(++_seq, why);

  void _fail(int seq, planner.MenuScanError why) {
    if (isDisposed || seq != _seq) return;
    result = null;
    error = why;
    status = MenuScanStatus.error;
    notifyListeners();
  }
}
