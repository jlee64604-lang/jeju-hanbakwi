import 'package:flutter/material.dart';

import 'audio/voice_recorder.dart';
import 'auth/auth_service.dart';
import 'bootstrap.dart';
import 'tamra_app.dart';

/// TAMRA JEJU 전용 앱의 시작점. 제주 한 바퀴 화면 없이 TAMRA 만 뜹니다.
/// 실행: `flutter run -t lib/main_tamra.dart --dart-define-from-file=env.json`
Future<void> main() async {
  final deps = await bootstrap(loginCallback: tamraLoginCallback);
  runApp(TamraApp(api: deps.api, auth: deps.auth, aiKey: deps.aiKey, recorderFactory: DeviceVoiceRecorder.new));
}
