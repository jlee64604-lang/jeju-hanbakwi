import 'package:flutter/material.dart';

import 'app.dart';
import 'audio/voice_recorder.dart';
import 'bootstrap.dart';

/// 제주 한 바퀴 앱의 시작점(하단 탭 6개, 마지막이 TAMRA). TAMRA 만 뜨는 앱은 `main_tamra.dart`.
Future<void> main() async {
  final deps = await bootstrap();
  runApp(JejuApp(api: deps.api, auth: deps.auth, aiKey: deps.aiKey, recorderFactory: DeviceVoiceRecorder.new));
}
