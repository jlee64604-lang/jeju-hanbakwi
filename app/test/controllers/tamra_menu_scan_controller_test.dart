import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/api/api_client.dart';
import 'package:jeju_hanbakwi/controllers/tamra_menu_scan_controller.dart';
import 'package:jeju_hanbakwi/tamra/tamra_planner.dart' as planner;

import '../support.dart';

void main() {
  group('TamraMenuScanController', () {
    test('사진을 보내면 결과를 받고, 끝나면 onFinished 를 부른다', () async {
      final api = FakeApi();
      var finished = 0;
      final c = TamraMenuScanController(api: api, onFinished: () => finished++);
      expect(c.status, ScanStatus.idle);
      await c.scan('QUJD');
      expect(api.menuScanCalls, ['QUJD']);
      expect(c.status, ScanStatus.done);
      expect(c.kind, 'menu');
      expect(c.counts, (matched: 1, confirm: 1, unknown: 1));
      expect(finished, 1);
    });

    test('후보 고르기 · 아니에요가 개수를 바꾸고, 다시 찍기(clear)는 비운다', () async {
      final c = TamraMenuScanController(api: FakeApi());
      await c.scan('QUJD');
      c.choose(1, 'jeonbok-juk');
      expect(c.counts, (matched: 2, confirm: 0, unknown: 1));
      c.reject(2); // 이미 실패인 줄 — 그대로 실패
      expect(c.counts.unknown, 1);
      c.clear();
      expect(c.status, ScanStatus.idle);
      expect(c.items, isEmpty);
    });

    test('로그인이 필요하면 block=login, 그 밖의 오류는 갈래를 정하고, 다시 시도는 같은 사진을 보낸다', () async {
      final api = FakeApi()..menuScanError = const ApiException('로그인이 필요해요', statusCode: 401);
      final c = TamraMenuScanController(api: api);
      await c.scan('QUJD');
      expect(c.status, ScanStatus.error);
      expect(c.block, planner.AiBlock.login);
      expect(c.failure, isNull);

      api.menuScanError = const ApiException('못 읽었어요', statusCode: 422);
      await c.retry();
      expect(api.menuScanCalls, ['QUJD', 'QUJD']);
      expect(c.block, isNull);
      expect(c.failure, planner.ScanError.retake);

      api.menuScanError = const ApiException('연결 안 됨');
      await c.retry();
      expect(c.failure, planner.ScanError.offline);

      api.menuScanError = const ApiException('한도', statusCode: 429, code: 'quota_exhausted');
      await c.retry();
      expect(c.block, planner.AiBlock.quotaOut);
    });

    test('고른 사진은 내용으로 종류를 가려 보내고, 사진이 아니거나 4MB 를 넘으면 서버를 부르지 않는다', () async {
      final api = FakeApi();
      final c = TamraMenuScanController(api: api);
      await c.scanBytes(Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 1, 2]));
      expect(api.menuScanTypes, ['image/png']);
      expect(c.status, ScanStatus.done);

      await c.scanBytes(Uint8List.fromList([1, 2, 3, 4]));
      expect(c.failure, planner.ScanError.badPhoto);
      expect(c.status, ScanStatus.error);

      await c.scanBytes(Uint8List(planner.photoMaxBytes + 1)..setRange(0, 3, [0xFF, 0xD8, 0xFF]));
      expect(c.failure, planner.ScanError.tooLarge);
      expect(api.menuScanCalls, hasLength(1)); // 위 두 번은 서버로 안 감
    });
  });
}
