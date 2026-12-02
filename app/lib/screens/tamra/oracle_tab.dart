import 'package:flutter/material.dart';

import '../../controllers/tamra_controller.dart';
import '../../tamra/tamra_content.dart';
import '../../tamra/tamra_strings.dart';
import '../../theme.dart';
import 'tamra_widgets.dart';

/// 신탁 퀴즈: 풍미 · 풍경 · 페이스 세 가지를 고르면 수호신(코스)과 술을 알려 줍니다(AI 없이 규칙으로).
class OracleTab extends StatelessWidget {
  const OracleTab({super.key, required this.c, required this.goTab});
  final TamraController c;
  final ValueChanged<int> goTab;

  @override
  Widget build(BuildContext context) {
    final s = TamraStrings.of(c.lang);
    final steps = s.steps;
    return TamraPage(
      children: [
        TamraHeader(eyebrow: 'Myth & Tasting Oracle', title: s.oracleTitle, lead: s.oracleLead),
        for (var i = 0; i < steps.length; i++) ...[
          Text(steps[i].title, style: const TextStyle(color: TamraColors.gold, fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          for (final o in steps[i].options)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _OptionCard(
                emoji: stepEmoji[o.value] ?? '',
                name: o.name,
                sub: o.sub,
                selected: c.answers[stepKeys[i]] == o.value,
                onTap: () => c.pick(stepKeys[i], o.value),
              ),
            ),
          const SizedBox(height: 16),
        ],
        GradButton(label: '✦ ${s.oracleBtn}', onPressed: c.reveal, expand: true),
        if (c.needAll)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(s.need, textAlign: TextAlign.center, style: const TextStyle(color: TamraColors.wrong)),
          ),
        if (c.oracle != null) ...[const SizedBox(height: 24), _Result(c: c, s: s, goTab: goTab)],
      ],
    );
  }
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({required this.emoji, required this.name, required this.sub, required this.selected, required this.onTap});
  final String emoji;
  final String name;
  final String sub;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? const Color(0xFF1F2633) : TamraColors.surface2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TamraRadius.small),
          side: BorderSide(color: selected ? TamraColors.gold : TamraColors.line, width: selected ? 2 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(TamraRadius.small),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Text(emoji, style: const TextStyle(fontSize: 22)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(sub, style: const TextStyle(color: TamraColors.muted, fontSize: 13)),
                    ],
                  ),
                ),
                if (selected) const Icon(Icons.check_circle, color: TamraColors.gold),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Result extends StatelessWidget {
  const _Result({required this.c, required this.s, required this.goTab});
  final TamraController c;
  final TamraStrings s;
  final ValueChanged<int> goTab;

  @override
  Widget build(BuildContext context) {
    final r = c.oracle!;
    final x = r.course.text(c.lang);
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: TamraColors.surface2,
        borderRadius: BorderRadius.circular(TamraRadius.card),
        border: Border.all(color: TamraColors.gold),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(r.course.emoji, style: const TextStyle(fontSize: 40)),
          const SizedBox(height: 8),
          Eyebrow(s.resultDeity),
          Text('${x.deity} · ${x.theme}', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          Text(x.myth),
          const SizedBox(height: 8),
          Text(r.deep ? s.paceDeep : s.paceBalance, style: const TextStyle(color: TamraColors.muted)),
          const SizedBox(height: 20),
          Eyebrow(s.resultSpirit),
          const SizedBox(height: 4),
          Text(x.spirit, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
          TasteMeters(tasting: r.course.tasting, s: s),
          const SizedBox(height: 8),
          Text('“${x.flavor}”', style: const TextStyle(fontStyle: FontStyle.italic)),
          if (r.flavorCourse.id != r.course.id)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(s.alsoTry(r.flavorCourse.text(c.lang).spirit), style: const TextStyle(color: TamraColors.muted)),
            ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              GradButton(
                label: '${s.seeCourse} →',
                onPressed: () {
                  c.selectCourse(r.course.id);
                  goTab(2);
                },
              ),
              OutlinedButton(onPressed: c.resetOracle, child: Text(s.retry)),
            ],
          ),
          const SizedBox(height: 10),
          Text(s.resultNote, style: const TextStyle(color: TamraColors.muted, fontSize: 12.5)),
        ],
      ),
    );
  }
}
