import 'package:flutter/material.dart';

import '../../controllers/tamra_controller.dart';
import '../../tamra/tamra_content.dart';
import '../../tamra/tamra_strings.dart';
import '../../theme.dart';
import 'tamra_dialogs.dart';
import 'tamra_widgets.dart';

/// 신화 × 핫플 투어: 코스 셋 중 하나를 고르면 신화 · 술 · 하루 일정(Core × Light)을 보여 줍니다.
class TourTab extends StatelessWidget {
  const TourTab({super.key, required this.c});
  final TamraController c;

  @override
  Widget build(BuildContext context) {
    final s = TamraStrings.of(c.lang);
    final course = c.course;
    final x = course.text(c.lang);
    return TamraPage(
      children: [
        TamraHeader(eyebrow: 'Core × Light Balanced Curation', title: s.tourTitle, lead: s.tourLead),
        Wrap(spacing: 8, runSpacing: 8, children: [
          _Legend(text: s.legendCore, color: TamraColors.gold),
          _Legend(text: s.legendLight, color: TamraColors.light),
        ]),
        const SizedBox(height: 16),
        for (var i = 0; i < tamraCourses.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _CourseButton(
              index: i,
              course: tamraCourses[i],
              lang: c.lang,
              selected: tamraCourses[i].id == c.courseId,
              onTap: () => c.selectCourse(tamraCourses[i].id),
            ),
          ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(x.region, style: const TextStyle(color: TamraColors.orange, fontSize: 13, fontWeight: FontWeight.w700)),
                Text('${x.deity} · ${x.theme}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                const SizedBox(height: 16),
                LabeledBox(label: '📜 ${s.mythNarr}', child: Text(x.myth)),
                LabeledBox(
                  label: '🍶 ${s.spiritTerroir}',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(x.spirit, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
                      Text(x.flavor, style: const TextStyle(color: TamraColors.muted, fontSize: 14)),
                      const SizedBox(height: 10),
                      Wrap(spacing: 6, runSpacing: 6, children: [
                        for (final tag in x.ingredients.split(RegExp(r'[,、]\s*')))
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                            decoration: BoxDecoration(color: const Color(0xFF222D3C), borderRadius: BorderRadius.circular(8)),
                            child: Text('#${tag.trim()}', style: const TextStyle(color: TamraColors.gold, fontSize: 12.5)),
                          ),
                      ]),
                      const SizedBox(height: 10),
                      TasteMeters(tasting: course.tasting, s: s),
                    ],
                  ),
                ),
                GradButton(label: '📍 ${s.lmBtn}', onPressed: () => showLastMile(context, c), expand: true),
                const SizedBox(height: 18),
                _NoDrive(text: s.noDrive),
                const SizedBox(height: 24),
                Text(s.itinTitle, style: const TextStyle(color: TamraColors.muted, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 1.5)),
                const SizedBox(height: 12),
                _Slot(core: true, kind: s.coreKind, time: '11:00', title: '1. ${s.itin1} · ${x.spirit}', body: x.flavor),
                _Slot(core: true, kind: s.coreKind, time: '12:30', title: '2. ${s.itin2}: ${x.food}', body: x.pairing),
                _Slot(core: false, kind: s.lightKind, time: '14:30', title: '3. ${s.itin3}: ${x.place}', body: x.activity),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// 음주운전 금지 안내 상자. 웹 TAMRA 의 `.no-drive` 와 같은 모양(빨간 테두리 · 옅은 바탕).
class _NoDrive extends StatelessWidget {
  const _NoDrive({required this.text});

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

class _Legend extends StatelessWidget {
  const _Legend({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Text('● $text', style: TextStyle(color: color, fontSize: 12.5, fontWeight: FontWeight.w700)),
      );
}

class _CourseButton extends StatelessWidget {
  const _CourseButton({required this.index, required this.course, required this.lang, required this.selected, required this.onTap});
  final int index;
  final TamraCourse course;
  final TamraLang lang;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final x = course.text(lang);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: TamraColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TamraRadius.small),
          side: BorderSide(color: selected ? TamraColors.gold : TamraColors.line, width: selected ? 2 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(TamraRadius.small),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('COURSE 0${index + 1} · ${x.short}', style: const TextStyle(color: TamraColors.orange, fontSize: 11.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text('${course.emoji} ${x.deity} · ${x.theme}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                Text('${x.spirit} × ${x.food}', style: const TextStyle(color: TamraColors.muted, fontSize: 13)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Slot extends StatelessWidget {
  const _Slot({required this.core, required this.kind, required this.time, required this.title, required this.body});
  final bool core;
  final String kind;
  final String time;
  final String title;
  final String body;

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
          ],
        ),
      ),
    );
  }
}
