import 'package:flutter/material.dart';

/// TAMRA JEJU 로고 그림 "병 속 한라산" — 술의 수면이 한라산 능선(꼭대기 백록담)이 됩니다.
/// 웹 머리글(web/public/tamra/index.html)의 SVG 와 같은 좌표를 씁니다(가로 105~175, 세로 40~172).
/// 그림 파일 · 새 패키지 없이 그리려고 CustomPainter 로 직접 그립니다.
class TamraLogoMark extends StatelessWidget {
  const TamraLogoMark({super.key, this.height = 24, this.color = const Color(0xFF1D1206)});

  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: height * _w / _h,
      height: height,
      child: CustomPaint(painter: TamraLogoPainter(color)),
    );
  }
}

const double _x0 = 105, _y0 = 40, _w = 70, _h = 132;

class TamraLogoPainter extends CustomPainter {
  TamraLogoPainter(this.color);
  final Color color;

  /// 술(= 한라산 능선). 웹 SVG 의 path 를 그대로 옮겼습니다.
  static Path liquid() => Path()
    ..moveTo(111, 141)
    ..quadraticBezierTo(123, 136, 129, 125)
    ..quadraticBezierTo(133, 117, 136.5, 116.5)
    ..quadraticBezierTo(140, 119, 143.5, 116.5)
    ..quadraticBezierTo(147, 117, 151, 125)
    ..quadraticBezierTo(157, 136, 169, 141)
    ..lineTo(169, 160)
    ..quadraticBezierTo(169, 168, 161, 168)
    ..lineTo(119, 168)
    ..quadraticBezierTo(111, 168, 111, 160)
    ..close();

  /// 병 테두리(목 → 어깨 → 몸통).
  static Path bottle() => Path()
    ..moveTo(131, 53)
    ..lineTo(131, 72)
    ..quadraticBezierTo(110, 80, 110, 98)
    ..lineTo(110, 160)
    ..quadraticBezierTo(110, 168, 118, 168)
    ..lineTo(162, 168)
    ..quadraticBezierTo(170, 168, 170, 160)
    ..lineTo(170, 98)
    ..quadraticBezierTo(170, 80, 149, 72)
    ..lineTo(149, 53)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.height / _h;
    canvas
      ..scale(s)
      ..translate(-_x0, -_y0);
    final fill = Paint()..color = color;
    canvas.drawPath(liquid(), fill);
    canvas.drawPath(
      bottle(),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeJoin = StrokeJoin.round,
    );
    // 병마개
    canvas.drawRRect(RRect.fromLTRBR(126, 42, 154, 52, const Radius.circular(3)), fill);
  }

  @override
  bool shouldRepaint(TamraLogoPainter old) => old.color != color;
}
