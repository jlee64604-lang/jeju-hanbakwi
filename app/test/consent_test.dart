// 개인정보 동의: 기록 판단 · 구글 로그인 앞의 문(처음에만 묻고, 거절하면 로그인하지 않음, 방침 버전이 바뀌면 다시 묻기).
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/auth/consent.dart';

import 'support.dart';

void main() {
  group('동의 기록', () {
    test('지금 방침 버전의 기록만 동의로 본다', () {
      expect(consentOk(consentRecord(DateTime.utc(2026, 12, 4))), isTrue);
      expect(consentOk(null), isFalse);
      expect(consentOk(''), isFalse);
      expect(consentOk('깨진 글'), isFalse);
      expect(consentOk('{"version":"2020-01-01","at":"2026-12-04T00:00:00Z"}'), isFalse); // 옛 버전
      expect(consentOk('{"version":"$consentVersion"}'), isFalse); // 시각 없음
      expect(consentOk('{"version":"$consentVersion","at":""}'), isFalse);
    });

    test('기록에는 버전과 시각만 있고 이름 · 이메일은 없다', () {
      final raw = consentRecord(DateTime.utc(2026, 12, 4, 1, 2, 3));
      expect(raw, contains(consentVersion));
      expect(raw, contains('2026-12-04T01:02:03'));
      expect(raw, isNot(contains('@')));
    });
  });

  group('구글 로그인 앞의 동의', () {
    test('처음에는 묻고, 동의하면 기록을 남기고 로그인한다. 다음부터는 묻지 않는다', () async {
      final auth = LoginAuth();
      var asked = 0;
      await auth.signInWithConsent(() async {
        asked++;
        return true;
      });
      expect(asked, 1);
      expect(auth.signInCalls, 1);
      expect(consentOk(await auth.consentStore.read()), isTrue);

      await auth.signInWithConsent(() async {
        asked++;
        return true;
      });
      expect(asked, 1); // 다시 묻지 않는다
      expect(auth.signInCalls, 2);
    });

    test('거절하면 로그인하지 않고 기록도 남기지 않는다', () async {
      final auth = LoginAuth();
      await auth.signInWithConsent(() async => false);
      expect(auth.signInCalls, 0);
      expect(await auth.consentStore.read(), isNull);
    });

    test('방침 버전이 옛것이면 다시 묻는다', () async {
      final auth = LoginAuth();
      await auth.consentStore.write('{"version":"2020-01-01","at":"2020-01-01T00:00:00Z"}');
      var asked = 0;
      await auth.signInWithConsent(() async {
        asked++;
        return true;
      });
      expect(asked, 1);
      expect(auth.signInCalls, 1);
    });

    test('로그인 설정이 없으면 묻지도 않는다', () async {
      final auth = FakeAuthOff();
      var asked = 0;
      await auth.signInWithConsent(() async {
        asked++;
        return true;
      });
      expect(asked, 0);
    });
  });
}
