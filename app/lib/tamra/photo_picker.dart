import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

enum PhotoSource { camera, gallery }

/// 사진 한 장을 골라 바이트로 돌려줍니다(취소하면 null). 화면은 이 함수 모양만 알아서, 테스트에서는 가짜로 바꿉니다.
typedef PhotoPicker = Future<Uint8List?> Function(PhotoSource source);

/// 긴 변 1500px · 품질 85 로 줄여 받습니다 — 서버(Vercel) 요청 크기 4.5MB 제한과 웹 화면의 줄이는 크기(1500px)와 같게.
Future<Uint8List?> pickPhotoFromDevice(PhotoSource source) async {
  final file = await ImagePicker().pickImage(
    source: source == PhotoSource.camera ? ImageSource.camera : ImageSource.gallery,
    maxWidth: 1500,
    maxHeight: 1500,
    imageQuality: 85,
  );
  return file?.readAsBytes();
}
