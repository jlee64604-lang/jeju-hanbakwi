import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../tamra/tamra_content.dart';
import '../../tamra/tamra_strings.dart';
import '../../theme.dart';

/// TAMRA 각 칸(탭)이 쓰는 작은 조각들. 웹의 .eyebrow · .card · .box · .meter 에 해당합니다.

/// 칸 머리: 영문 작은 제목 · 큰 제목 · 설명.
class TamraHeader extends StatelessWidget {
  const TamraHeader({super.key, required this.eyebrow, required this.title, this.lead});
  final String eyebrow;
  final String title;
  final String? lead;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Eyebrow(eyebrow),
        const SizedBox(height: 6),
        Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, height: 1.3)),
        if (lead != null) ...[
          const SizedBox(height: 8),
          Text(lead!, style: const TextStyle(color: TamraColors.muted, height: 1.6)),
        ],
        const SizedBox(height: 20),
      ],
    );
  }
}

class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text.toUpperCase(),
        style: const TextStyle(color: TamraColors.orange, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 2),
      );
}

/// 칸 하나의 스크롤 틀. 넓은 화면에서는 가운데로 모읍니다.
class TamraPage extends StatelessWidget {
  const TamraPage({super.key, required this.children, this.controller});
  final List<Widget> children;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    return ListView(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 48),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
          ),
        ),
      ],
    );
  }
}

/// 테두리 있는 상자(웹의 .box · .slot).
class TamraBox extends StatelessWidget {
  const TamraBox({super.key, required this.child, this.color = TamraColors.surface2, this.borderColor = TamraColors.line, this.dashed = false, this.padding = const EdgeInsets.all(16)});
  final Widget child;
  final Color color;
  final Color borderColor;
  final bool dashed; // 라이트(Light) 일정은 점선 느낌으로 옅게
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(TamraRadius.small),
        border: Border.all(color: dashed ? borderColor.withValues(alpha: 0.6) : borderColor, width: dashed ? 1.2 : 1),
      ),
      child: child,
    );
  }
}

/// 금색 작은 제목 + 본문(웹의 .box .label).
class LabeledBox extends StatelessWidget {
  const LabeledBox({super.key, required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TamraBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: TamraColors.gold, fontSize: 13, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              child,
            ],
          ),
        ),
      );
}

/// 금색 → 주황 그라데이션 버튼(웹의 .btn-grad). 눈에 띄어야 하는 첫 행동에만 씁니다.
class GradButton extends StatelessWidget {
  const GradButton({super.key, required this.label, required this.onPressed, this.expand = false});
  final String label;
  final VoidCallback onPressed;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final button = DecoratedBox(
      decoration: BoxDecoration(gradient: TamraColors.grad, borderRadius: BorderRadius.circular(TamraRadius.small)),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(TamraRadius.small),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF1D1206), fontWeight: FontWeight.w700, fontSize: 15),
            ),
          ),
        ),
      ),
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// 당도 · 산미 · 바디감 막대(1 ~ 5).
class TasteMeters extends StatelessWidget {
  const TasteMeters({super.key, required this.tasting, required this.s});
  final Tasting tasting;
  final TamraStrings s;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          _Meter(label: s.sweetness, value: tasting.sweetness),
          _Meter(label: s.acidity, value: tasting.acidity),
          _Meter(label: s.body, value: tasting.body),
        ],
      );
}

class _Meter extends StatelessWidget {
  const _Meter({required this.label, required this.value});
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label $value / 5',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            SizedBox(width: 62, child: Text(label, style: const TextStyle(fontSize: 14))),
            for (var n = 1; n <= 5; n++)
              Expanded(
                child: Container(
                  height: 9,
                  margin: const EdgeInsets.symmetric(horizontal: 2.5),
                  decoration: BoxDecoration(
                    color: n <= value ? null : TamraColors.line,
                    gradient: n <= value ? TamraColors.grad : null,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
            SizedBox(width: 22, child: Text('$value', textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w700))),
          ],
        ),
      ),
    );
  }
}

/// 알약 모양 선택 단추(웹의 .filter). 날씨 단추는 [tone] 색으로 채웁니다.
class TamraFilter extends StatelessWidget {
  const TamraFilter({super.key, required this.label, required this.selected, required this.onTap, this.tone});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final color = tone ?? TamraColors.gold;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? color : TamraColors.surface,
        shape: StadiumBorder(side: BorderSide(color: selected ? color : (tone ?? TamraColors.line).withValues(alpha: tone == null ? 1 : 0.55))),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: selected ? TamraColors.bg : (tone ?? const Color(0xFFC9D1DC)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 불러오는 중 · 결과 없음 · 오류 안내 상자.
class TamraStateBox extends StatelessWidget {
  const TamraStateBox({super.key, required this.message, this.error = false, this.action});
  final String message;
  final bool error;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return TamraBox(
      color: TamraColors.surface,
      borderColor: error ? TamraColors.wrong.withValues(alpha: 0.5) : TamraColors.line,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          Text(message, style: TextStyle(color: error ? TamraColors.wrong : TamraColors.muted)),
          ?action,
        ],
      ),
    );
  }
}

/// AI 신탁 · 메뉴판 해독에서 함께 쓰는 모래시계 + 흐르는 로딩 막대 상자.
class TamraLoadingBox extends StatefulWidget {
  const TamraLoadingBox({super.key, required this.message, this.indicatorKey});
  final String message;
  final Key? indicatorKey;

  @override
  State<TamraLoadingBox> createState() => _TamraLoadingBoxState();
}

class _TamraLoadingBoxState extends State<TamraLoadingBox> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  late final Animation<double> _turns = TweenSequence<double>([
    TweenSequenceItem(tween: ConstantTween<double>(0.0), weight: 35),
    TweenSequenceItem(tween: Tween<double>(begin: 0.0, end: 0.5).chain(CurveTween(curve: Curves.easeInOut)), weight: 15),
    TweenSequenceItem(tween: ConstantTween<double>(0.5), weight: 35),
    TweenSequenceItem(tween: Tween<double>(begin: 0.5, end: 1.0).chain(CurveTween(curve: Curves.easeInOut)), weight: 15),
  ]).animate(_ctrl);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _ctrl.stop();
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return TamraBox(
      color: TamraColors.surface,
      borderColor: TamraColors.line,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            RotationTransition(
              key: widget.indicatorKey,
              turns: reduced ? const AlwaysStoppedAnimation(0) : _turns,
              child: const Text('⏳', style: TextStyle(fontSize: 18)),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(widget.message, style: const TextStyle(color: TamraColors.muted))),
          ]),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: 6,
              color: TamraColors.gold.withValues(alpha: 0.18),
              child: LayoutBuilder(
                builder: (context, c) {
                  final barWidth = c.maxWidth * 0.45;
                  return AnimatedBuilder(
                    animation: _ctrl,
                    builder: (context, child) {
                      final start = -barWidth * 0.35;
                      final dx = reduced ? 0.0 : start + (c.maxWidth - start) * Curves.easeInOut.transform(_ctrl.value);
                      return Transform.translate(offset: Offset(dx, 0), child: child);
                    },
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        width: barWidth,
                        height: 6,
                        decoration: BoxDecoration(
                          gradient: TamraColors.grad,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 바깥 앱(지도 · 사진 출처)으로 엽니다. 열 수 없어도 화면은 그대로 둡니다.
Future<void> openExternal(Uri url) async {
  try {
    await launchUrl(url, mode: LaunchMode.externalApplication);
  } catch (_) {}
}

/// 음주운전 금지 안내 상자. 웹 TAMRA 의 `.no-drive` 와 같은 모양(빨간 테두리 · 옅은 바탕).
class NoDriveNote extends StatelessWidget {
  const NoDriveNote({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: TamraColors.wrong.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(TamraRadius.small),
          border: Border.all(color: TamraColors.wrong),
        ),
        child: Text('🚫 $text', style: const TextStyle(color: TamraColors.ink, fontSize: 14, fontWeight: FontWeight.w700, height: 1.6)),
      );
}

/// 하루 일정의 한 칸. Core(양조장 · 음식)는 금색 실선, Light(장소)는 점선.
class ItinSlot extends StatelessWidget {
  const ItinSlot({super.key, required this.core, required this.kind, required this.time, required this.title, required this.body, this.action});
  final bool core;
  final String kind;
  final String time;
  final String title;
  final String body;

  /// 칸 아래쪽 단추(예: ☆ 담기). 없으면 비워 둡니다.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final color = core ? TamraColors.gold : TamraColors.light;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TamraBox(
        dashed: !core,
        borderColor: core ? TamraColors.line : TamraColors.light,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(99)),
                    child: Text(kind, style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w700)),
                  ),
                ),
                const Spacer(),
                Text(time, style: const TextStyle(color: TamraColors.muted, fontSize: 13)),
              ],
            ),
            const SizedBox(height: 10),
            Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(body, style: const TextStyle(color: TamraColors.muted, fontSize: 14.5)),
            if (action != null) ...[const SizedBox(height: 10), action!],
          ],
        ),
      ),
    );
  }
}
