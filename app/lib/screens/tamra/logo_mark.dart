import 'package:flutter/material.dart';

/// 앱 아이콘과 같은 "병 속 한라산" 모양(웹 머리글 로고 SVG 와 같은 좌표).
/// 패키지 없이 그리려고 SVG 의 viewBox(105 40 70 132)를 그대로 옮겨 크기만 맞춥니다.
class TamraBottleMark extends CustomPainter {
  const TamraBottleMark({this.ink = const Color(0xFF1D1206)});

  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 70, size.height / 132);
    canvas.translate(-105, -40);

    // 병 속 한라산(채움)
    final mountain = Path()
      ..moveTo(111, 141)
      ..quadraticBezierTo(123, 136, 129, 125)
      ..quadraticBezierTo(133, 117, 136.5, 116.5)
      ..quadraticBezierTo(140, 119, 143.5, 116.5)
      ..quadraticBezierTo(147, 117, 151, 125)
      ..quadraticBezierTo(157, 136, 169, 141)
      ..lineTo(169, 160)
      ..relativeQuadraticBezierTo(0, 8, -8, 8)
      ..relativeLineTo(-44, 0)
      ..relativeQuadraticBezierTo(-8, 0, -8, -8)
      ..close();
    canvas.drawPath(mountain, Paint()..color = ink);

    // 병 윤곽
    final bottle = Path()
      ..moveTo(131, 53)
      ..relativeLineTo(0, 19)
      ..relativeQuadraticBezierTo(-21, 8, -21, 26)
      ..relativeLineTo(0, 62)
      ..relativeQuadraticBezierTo(0, 8, 8, 8)
      ..relativeLineTo(44, 0)
      ..relativeQuadraticBezierTo(8, 0, 8, -8)
      ..relativeLineTo(0, -62)
      ..relativeQuadraticBezierTo(0, -18, -21, -26)
      ..relativeLineTo(0, -19)
      ..close();
    canvas.drawPath(
      bottle,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeJoin = StrokeJoin.round,
    );

    // 병마개
    canvas.drawRRect(RRect.fromLTRBR(126, 42, 154, 52, const Radius.circular(3)), Paint()..color = ink);
  }

  @override
  bool shouldRepaint(TamraBottleMark old) => old.ink != ink;
}
