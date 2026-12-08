import 'package:flutter/material.dart';

import 'api/api_client.dart';
import 'app_scope.dart';
import 'audio/voice_recorder.dart';
import 'auth/ai_key_store.dart';
import 'auth/auth_service.dart';
import 'auth/favorites_store.dart';
import 'brand.dart';
import 'screens/tamra/tamra_screen.dart';
import 'screens/tamra/tamra_splash.dart';
import 'tamra/tamra_storage.dart';
import 'theme.dart';
import 'widgets/dismiss_keyboard.dart';

/// TAMRA JEJU 전용 앱의 뿌리. 제주 한 바퀴의 하단 탭 · 다른 화면 없이 TAMRA 화면 하나만 보여 줍니다.
/// [AppScope] 는 TAMRA 화면이 api · auth 를 꺼내 쓰는 문이라 같은 것을 넣습니다.
class TamraApp extends StatefulWidget {
  const TamraApp({super.key, required this.api, required this.auth, required this.aiKey, this.recorderFactory, this.storage, this.splash = const Duration(milliseconds: 2800)});
  final ApiClient api;
  final AuthService auth;
  final AiKeyStore aiKey;

  /// 말하기 녹음기를 만드는 함수(실제 앱만 넣음). 비어 있으면 말하기 단추가 없습니다.
  final VoiceRecorder Function()? recorderFactory;

  /// 언어 · 스탬프 · 리스트를 둘 곳. 비우면 기기 저장소(테스트는 메모리 저장소를 넣음).
  final TamraStorage? storage;

  /// 시작 화면(병 속 한라산이 차오름)을 보여 줄 시간. 0 이면 건너뜁니다(테스트).
  final Duration splash;

  @override
  State<TamraApp> createState() => _TamraAppState();
}

class _TamraAppState extends State<TamraApp> {
  late final ShellController _shell = ShellController();
  late final FavoritesStore _favorites = FavoritesStore(api: widget.api, auth: widget.auth);

  @override
  void dispose() {
    _favorites.dispose();
    _shell.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      api: widget.api,
      auth: widget.auth,
      favorites: _favorites,
      shell: _shell,
      aiKey: widget.aiKey,
      recorderFactory: widget.recorderFactory,
      child: MaterialApp(
        title: Brand.tamraName,
        debugShowCheckedModeBanner: false,
        theme: buildTamraTheme(),
        builder: (context, child) => DismissKeyboard(child: child ?? const SizedBox.shrink()),
        home: TamraSplash(duration: widget.splash, child: TamraScreen(storage: widget.storage)),
      ),
    );
  }
}
