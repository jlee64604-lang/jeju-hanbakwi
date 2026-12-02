import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// TAMRA 화면이 기기에 기억하는 값(언어 · 스탬프 · 내 탐라 리스트)을 두는 곳.
/// 웹은 브라우저 localStorage 에 두었고, 앱은 이미 쓰고 있는 기기 저장소 패키지를 다시 씁니다(새 라이브러리 없이).
/// 테스트에서는 [MemoryTamraStorage] 를 넣습니다.
abstract class TamraStorage {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

class DeviceTamraStorage implements TamraStorage {
  static const _prefix = 'tamra_';
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  @override
  Future<String?> read(String key) => _storage.read(key: '$_prefix$key');

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: '$_prefix$key', value: value);
}

class MemoryTamraStorage implements TamraStorage {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;
}
