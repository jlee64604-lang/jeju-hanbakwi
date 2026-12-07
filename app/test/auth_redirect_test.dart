import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/auth/auth_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('loginRedirectUrl', () {
    test('웹은 지금 열려 있는 주소의 origin 으로 돌아온다', () {
      final url = loginRedirectUrl(
        isWeb: true,
        base: Uri.parse('https://hanbakwi-app.vercel.app/#/planner'),
      );
      expect(url, 'https://hanbakwi-app.vercel.app');
    });

    test('로컬 크롬 실행도 포트까지 그대로', () {
      final url = loginRedirectUrl(isWeb: true, base: Uri.parse('http://localhost:5062/'));
      expect(url, 'http://localhost:5062');
    });

    test('앱은 AndroidManifest 와 같은 딥링크로 돌아온다', () {
      final url = loginRedirectUrl(isWeb: false, base: Uri.parse('http://localhost:5062/'));
      expect(url, 'com.goldmagnet.jejuhanbakwi://login-callback');
      expect(url, appLoginCallback);
    });

    test('TAMRA 전용 앱은 자기 딥링크(com.goldmagnet.tamrajeju)로 돌아오고, 웹은 callback 과 상관없이 origin', () {
      expect(tamraLoginCallback, 'com.goldmagnet.tamrajeju://login-callback');
      expect(loginRedirectUrl(isWeb: false, base: Uri.parse('http://localhost/'), callback: tamraLoginCallback), tamraLoginCallback);
      expect(loginRedirectUrl(isWeb: true, base: Uri.parse('https://x.app/#/a'), callback: tamraLoginCallback), 'https://x.app');
    });

    test('AuthService 는 기본으로 제주 한 바퀴 딥링크, TAMRA 는 넘긴 값을 쓴다', () {
      expect(AuthService.disabled().loginCallback, appLoginCallback);
      expect(AuthService(configured: false, loginCallback: tamraLoginCallback).loginCallback, tamraLoginCallback);
    });
  });

  group('로그인 뒤 로그인 브라우저 닫기', () {
    test('새로 로그인한 순간(signedIn)에만 로그인용 브라우저 창을 닫는다', () {
      var closed = 0;
      final auth = AuthService(configured: false, closeBrowser: () async => closed++);
      auth.handleAuthState(AuthChangeEvent.signedIn, null);
      expect(closed, 1);
      for (final e in [AuthChangeEvent.initialSession, AuthChangeEvent.tokenRefreshed, AuthChangeEvent.signedOut, AuthChangeEvent.userUpdated]) {
        auth.handleAuthState(e, null);
      }
      expect(closed, 1, reason: '다른 이벤트에서는 닫지 않는다');
    });

    test('닫기가 실패해도 상태 알림은 그대로 간다', () {
      final auth = AuthService(configured: false, closeBrowser: () async => throw StateError('닫을 창 없음'));
      var notified = 0;
      auth.addListener(() => notified++);
      auth.handleAuthState(AuthChangeEvent.signedIn, null);
      expect(notified, 1);
    });
  });
}
