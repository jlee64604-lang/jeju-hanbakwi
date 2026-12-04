import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// 개인정보 수집 · 이용 동의. 웹(web/public/tamra/planner.js 의 CONSENT_VERSION)과 같은 방침 버전을 씁니다.
/// 방침이 바뀌면 이 값을 올려, 옛 동의를 가진 사람에게 다시 묻습니다.
const String consentVersion = '2026-12-04';

/// 저장된 글(JSON)이 지금 방침 버전에 대한 동의인가. 비었거나 깨졌거나 옛 버전이면 false.
bool consentOk(String? raw) {
  if (raw == null || raw.isEmpty) return false;
  try {
    final record = _decode(raw);
    return record != null && record['version'] == consentVersion && record['at'] is String && (record['at'] as String).isNotEmpty;
  } catch (_) {
    return false;
  }
}

/// 동의 기록 한 줄(JSON 글). 언제 · 어느 버전인지만 남기고 이름 · 이메일은 넣지 않습니다.
String consentRecord(DateTime now) => '{"version":"$consentVersion","at":"${now.toUtc().toIso8601String()}"}';

Map<String, dynamic>? _decode(String raw) {
  final decoded = jsonDecode(raw);
  return decoded is Map<String, dynamic> ? decoded : null;
}

/// 동의 기록을 둘 곳. 테스트는 [MemoryConsentStore] 를 넣습니다.
abstract class ConsentStore {
  Future<String?> read();
  Future<void> write(String value);
}

class DeviceConsentStore implements ConsentStore {
  static const _key = 'privacy_consent';
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  @override
  Future<String?> read() => _storage.read(key: _key);

  @override
  Future<void> write(String value) => _storage.write(key: _key, value: value);
}

class MemoryConsentStore implements ConsentStore {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String v) async => value = v;
}
