import 'package:flutter/material.dart';

import '../../brand.dart';
import '../../theme.dart';
import '../../widgets/tamra_logo.dart';

/// 앱을 켠 직후 잠깐 보이는 시작 화면: 빈 병에 술이 차올라 수면이 한라산 능선이 됩니다.
/// [child](TAMRA 화면)는 아래에서 미리 만들어져 데이터를 불러오는 중이라, 이 시간이 곧 로딩 시간입니다.
/// [duration] 이 0 이면 시작 화면 없이 [child] 만 보여 줍니다(테스트용).
class TamraSplash extends StatefulWidget {
  const TamraSplash({super.key, required this.child, this.duration = const Duration(milliseconds: 2800)});

  final Widget child;
  final Duration duration;

  @override
  State<TamraSplash> createState() => _TamraSplashState();
}

class _TamraSplashState extends State<TamraSplash> with SingleTickerProviderStateMixin {
  // 0 ~ _fillEnd 까지 차오르고, 그 뒤로는 글자가 뜬 채 잠깐 머문 다음 사라집니다.
  static const double _fillEnd = 0.72;
  late final AnimationController _controller = AnimationController(vsync: this, duration: widget.duration);
  bool _fading = false;
  bool _gone = false;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    if (widget.duration == Duration.zero) {
      _gone = true;
      return;
    }
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) setState(() => _fading = true);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_gone || _started) return;
    _started = true;
    // "움직임 줄이기" 설정이면 차오르는 모습은 건너뛰고, 다 찬 그림만 잠깐 보여 줍니다.
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.duration = const Duration(milliseconds: 700);
      _controller.forward(from: _fillEnd + 0.1);
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_gone) return widget.child;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        IgnorePointer(
          ignoring: _fading,
          child: AnimatedOpacity(
            opacity: _fading ? 0 : 1,
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOut,
            onEnd: () {
              if (_fading && mounted) setState(() => _gone = true);
            },
            child: Material(
              key: const Key('tamra-splash'),
              color: TamraColors.bg,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final v = _controller.value;
                  final fill = Curves.easeInOutCubic.transform((v / _fillEnd).clamp(0.0, 1.0));
                  final text = Curves.easeOut.transform(((v - 0.5) / 0.25).clamp(0.0, 1.0));
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Semantics(
                          label: Brand.tamraName,
                          child: SizedBox(width: 120 * 70 / 132, height: 120, child: CustomPaint(painter: TamraFillPainter(fill))),
                        ),
                        const SizedBox(height: 28),
                        Opacity(
                          opacity: text,
                          child: const Column(
                            children: [
                              Text(Brand.tamraName, style: TextStyle(color: TamraColors.gold, fontSize: 22, fontWeight: FontWeight.w600, letterSpacing: 4)),
                              SizedBox(height: 6),
                              Text('MYTH & SPIRITS', style: TextStyle(color: TamraColors.muted, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 3)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// "병 속 한라산" 이 차오르는 그림. [fill] 0 = 빈 병(한라산 능선만 흐리게), 1 = 술이 가득 차 능선이 수면.
/// 좌표는 로고([TamraLogoPainter])와 같습니다(가로 105~175, 세로 40~172).
class TamraFillPainter extends CustomPainter {
  TamraFillPainter(this.fill);
  final double fill;

  // 한라산 능선만(로고 술 모양의 윗선). 아직 비어 있을 때 "여기까지 찬다"는 안내선.
  static Path ridge() => Path()
    ..moveTo(111, 141)
    ..quadraticBezierTo(123, 136, 129, 125)
    ..quadraticBezierTo(133, 117, 136.5, 116.5)
    ..quadraticBezierTo(140, 119, 143.5, 116.5)
    ..quadraticBezierTo(147, 117, 151, 125)
    ..quadraticBezierTo(157, 136, 169, 141);

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..scale(size.height / 132)
      ..translate(-105, -40);

    final bottle = TamraLogoPainter.bottle();
    canvas.drawPath(
      ridge(),
      Paint()
        ..color = TamraColors.gold.withValues(alpha: 0.35 * (1 - fill))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );

    // 술: 병 안쪽만 보이게 자르고, 맨 아래에서 제자리까지 올립니다(능선 모양이 그대로 올라옴).
    canvas
      ..save()
      ..clipPath(bottle)
      ..translate(0, (1 - fill) * 58);
    canvas.drawPath(
      TamraLogoPainter.liquid(),
      Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [TamraColors.gold, TamraColors.orange]).createShader(const Rect.fromLTRB(105, 116, 175, 168)),
    );
    final wave = Path()
      ..moveTo(120, 157)
      ..relativeQuadraticBezierTo(5, -3, 10, 0)
      ..relativeQuadraticBezierTo(5, 3, 10, 0)
      ..relativeQuadraticBezierTo(5, -3, 10, 0)
      ..relativeQuadraticBezierTo(5, 3, 10, 0);
    canvas.drawPath(
      wave,
      Paint()
        ..color = TamraColors.bg.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();

    final gold = Paint()..color = TamraColors.gold;
    canvas.drawPath(
      bottle,
      Paint()
        ..color = TamraColors.gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawRRect(RRect.fromLTRBR(126, 42, 154, 52, const Radius.circular(3)), gold);
  }

  @override
  bool shouldRepaint(TamraFillPainter old) => old.fill != fill;
}
