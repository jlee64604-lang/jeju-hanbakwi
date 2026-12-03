// 📷 메뉴판 찍기 상태(MenuScanController)를 가짜 서버로 확인합니다: 처음 → 읽는 중 → 결과 / 실패.
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/controllers/menu_scan_controller.dart';
import 'package:jeju_hanbakwi/tamra/tamra_planner.dart';

import '../support.dart';

final jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3]);

void main() {
  test('처음은 비어 있고, 보내면 읽는 중 → 결과(가상 모드 표시 · 가격 없음)', () async {
    final api = FakeApi();
    final c = MenuScanController(api: api);
    expect(c.status, MenuScanStatus.idle);
    final run = c.decode(jpeg);
    expect(c.status, MenuScanStatus.loading);
    expect(c.busy, true);
    await run;
    expect(c.status, MenuScanStatus.done);
    expect(api.menuCalls, ['image/jpeg']);
    expect(c.result!.mock, true);
    expect(c.result!.items.map((x) => x.original), ['몸국', '빙떡']);
    expect(c.result!.items.last.price, isNull);
  });

  test('서버가 422 면 "다시 찍어 주세요", 꺼지면 연결 안 됨', () async {
    final api = FakeApi()..menuFailStatus = 422;
    final c = MenuScanController(api: api);
    await c.decode(jpeg);
    expect(c.status, MenuScanStatus.error);
    expect(c.error, MenuScanError.retake);
    api.menuFailStatus = 0;
    await c.decode(jpeg);
    expect(c.error, MenuScanError.offline);
  });

  test('사진이 아니면 서버에 보내지 않는다', () async {
    final api = FakeApi();
    final c = MenuScanController(api: api);
    await c.decode(Uint8List.fromList('hello'.codeUnits));
    expect(c.error, MenuScanError.badPhoto);
    expect(api.menuCalls, isEmpty);
  });

  test('카메라를 쓸 수 없으면 그 까닭', () {
    final c = MenuScanController(api: FakeApi());
    c.fail(MenuScanError.noCamera);
    expect(c.status, MenuScanStatus.error);
    expect(c.error, MenuScanError.noCamera);
  });
}
