import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart' show closeInAppWebView;

import '../config.dart';
import 'consent.dart';

/// 앱(안드로이드)이 로그인 뒤 돌아올 딥링크 주소.
/// AndroidManifest.xml 의 intent-filter, Supabase 의 Redirect URLs 와 글자까지 같아야 합니다.
const String appLoginCallback = 'com.goldmagnet.jejuhanbakwi://login-callback';

/// TAMRA JEJU 전용 앱(`main_tamra.dart`)이 로그인 뒤 돌아올 딥링크. 앱마다 번들 ID 가 달라서 스킴도 따로 둡니다.
/// 안드로이드 `tamra` 버전의 manifest · iOS Info.plist · Supabase Redirect URLs 와 글자까지 같아야 합니다.
const String tamraLoginCallback = 'com.goldmagnet.tamrajeju://login-callback';

/// 로그인 뒤 돌아올 주소. 웹은 지금 열려 있는 주소의 origin(예: `https://내앱.vercel.app`), 앱은 딥링크.
/// 웹에서 비워 두면 Supabase 가 Site URL(Next.js 웹)로 보내 버리므로 꼭 넘깁니다.
/// 이 주소도 Supabase 의 Redirect URLs 에 있어야 합니다.
String loginRedirectUrl({required bool isWeb, required Uri base, String callback = appLoginCallback}) =>
    isWeb ? base.origin : callback;

/// 구글 로그인에 쓴 앱 안 브라우저(iOS 사파리 보기 창)를 닫습니다.
/// 로그인이 끝나 앱으로 돌아와도 이 창은 저절로 닫히지 않아 흰 화면이 앱 위에 남기 때문입니다.
/// 열린 창이 없거나 지원하지 않는 곳(웹 · 안드로이드 크롬 탭)에서는 아무 일도 하지 않습니다.
Future<void> closeLoginBrowser() async {
  if (kIsWeb) return;
  try {
    await closeInAppWebView();
  } catch (_) {
    // 닫을 창이 없거나 지원되지 않아도 로그인에는 영향이 없습니다.
  }
}

/// 로그인 상태를 들고 있는 곳. Supabase 는 "로그인"에만 씁니다.
/// (데이터 조회·저장은 전부 API 서버를 거칩니다.)
class AuthService extends ChangeNotifier {
  /// [configured] 가 false 면 Supabase 를 건드리지 않습니다(수업 초반, 설정 값이 비어 있을 때).
  AuthService({required this.configured, ConsentStore? consentStore, this.loginCallback = appLoginCallback, Future<void> Function() closeBrowser = closeLoginBrowser})
      : _closeBrowser = closeBrowser,
        consentStore = consentStore ?? (configured ? DeviceConsentStore() : MemoryConsentStore());

  /// 설정 값이 없는 상태(테스트나 수업 초반)용.
  AuthService.disabled()
      : configured = false,
        loginCallback = appLoginCallback,
        _closeBrowser = closeLoginBrowser,
        consentStore = MemoryConsentStore();

  final bool configured;

  /// 앱이 로그인 뒤 돌아올 딥링크(앱마다 다름: 제주 한 바퀴 [appLoginCallback], TAMRA [tamraLoginCallback]).
  final String loginCallback;

  /// 로그인에 성공하면 부르는 "로그인 브라우저 닫기"(테스트에서 바꿔 끼움).
  final Future<void> Function() _closeBrowser;

  /// 개인정보 수집 · 이용 동의 기록을 두는 곳.
  final ConsentStore consentStore;
  Session? _session;
  StreamSubscription<AuthState>? _subscription;

  bool get loggedIn => _session != null;

  /// API 요청의 `Authorization: Bearer` 에 넣을 토큰.
  String? get accessToken => _session?.accessToken;

  String? get email => _session?.user.email;

  /// Supabase.initialize 가 끝난 뒤에 불러 주세요.
  void start() {
    if (!configured) return;
    final auth = Supabase.instance.client.auth;
    _session = auth.currentSession;
    // 로그인·로그아웃·토큰 갱신이 일어날 때마다 세션이 바뀝니다.
    _subscription = auth.onAuthStateChange.listen(
      (data) => handleAuthState(data.event, data.session),
      // 오프라인이면 토큰 갱신 실패가 이 스트림으로 옵니다. 받지 않으면 처리되지 않은 오류로 남는데,
      // 다음 갱신 때 다시 시도되므로 여기서는 넘깁니다.
      onError: (_) {},
    );
  }

  /// 로그인 상태가 바뀔 때 부릅니다. 새로 로그인한 순간에는 로그인용 브라우저 창도 닫습니다.
  @visibleForTesting
  void handleAuthState(AuthChangeEvent event, Session? session) {
    _session = session;
    if (event == AuthChangeEvent.signedIn) unawaited(_closeBrowser().catchError((_) {})); // 닫기 실패가 로그인을 망치지 않게
    notifyListeners();
  }

  /// 구글 로그인. 웹은 지금 열려 있는 주소로, 앱은 딥링크로 돌아옵니다([loginRedirectUrl]).
  Future<void> signInWithGoogle() async {
    if (!configured) return;
    await Supabase.instance.client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: loginRedirectUrl(isWeb: kIsWeb, base: Uri.base, callback: loginCallback),
    );
  }

  /// 동의를 받은 뒤에 구글 로그인으로 갑니다. 지금 방침 버전에 동의한 기록이 있으면 묻지 않고 바로 갑니다.
  /// [askConsent] 는 동의 창을 띄워 동의했는지(true)를 돌려줍니다. 거절하면 로그인하지 않습니다.
  Future<void> signInWithConsent(Future<bool> Function() askConsent) async {
    if (!configured) return;
    if (!consentOk(await consentStore.read())) {
      if (!await askConsent()) return;
      await consentStore.write(consentRecord(DateTime.now()));
    }
    await signInWithGoogle();
  }

  Future<void> signOut() async {
    if (!configured) return;
    await Supabase.instance.client.auth.signOut();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

/// main.dart 에서 한 번 부르는 준비 함수.
Future<AuthService> createAuthService({String loginCallback = appLoginCallback}) async {
  if (Config.hasSupabase) {
    // 패키지 최신 버전은 anonKey 대신 publishableKey 라는 이름을 씁니다(같은 공개 키 자리).
    await Supabase.initialize(url: Config.supabaseUrl, publishableKey: Config.supabaseAnonKey);
  }
  return AuthService(configured: Config.hasSupabase, loginCallback: loginCallback)..start();
}
