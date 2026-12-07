import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/auth/auth_service.dart';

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
}
