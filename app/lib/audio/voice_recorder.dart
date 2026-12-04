import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:record/record.dart';

/// 말하기 녹음을 화면 · 컨트롤러와 떼어 두는 얇은 층(테스트에서는 가짜로 갈아 끼웁니다).
abstract class VoiceRecorder {
  /// 이 기기에서 녹음을 쓸 수 있는지(앱 웹 빌드는 쓰지 않음).
  bool get supported;

  /// 녹음을 시작합니다. 마이크 권한이 없으면 false.
  Future<bool> start();

  /// 녹음을 끝내고 16kHz 모노 WAV 바이트를 돌려줍니다. 실패하면 null.
  Future<Uint8List?> stop();

  /// 녹음 중이면 버립니다(화면을 떠날 때).
  Future<void> cancel();

  void dispose();
}

/// 서버(`POST /tamra/dialect/listen`)가 받는 16kHz 모노 WAV 로 녹음합니다.
/// 파일은 잠깐 임시 폴더에만 두고 읽자마자 지웁니다(소리를 남기지 않기 위해).
class DeviceVoiceRecorder implements VoiceRecorder {
  AudioRecorder? _rec;
  String? _path;

  @override
  bool get supported => !kIsWeb;

  @override
  Future<bool> start() async {
    final rec = _rec ??= AudioRecorder();
    if (!await rec.hasPermission()) return false;
    _path = '${Directory.systemTemp.path}/tamra_voice_${DateTime.now().microsecondsSinceEpoch}.wav';
    await rec.start(const RecordConfig(encoder: AudioEncoder.wav, sampleRate: 16000, numChannels: 1), path: _path!);
    return true;
  }

  @override
  Future<Uint8List?> stop() async {
    final path = await _rec?.stop() ?? _path;
    _path = null;
    if (path == null) return null;
    final file = File(path);
    try {
      return await file.readAsBytes();
    } on FileSystemException {
      return null;
    } finally {
      try {
        await file.delete();
      } on FileSystemException {
        // 이미 없으면 그대로 둡니다.
      }
    }
  }

  @override
  Future<void> cancel() async {
    if (_rec != null && await _rec!.isRecording()) await _rec!.cancel();
    _path = null;
  }

  @override
  void dispose() {
    _rec?.dispose();
  }
}
