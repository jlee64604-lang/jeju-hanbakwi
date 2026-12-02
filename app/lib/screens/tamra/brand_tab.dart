import 'package:flutter/material.dart';

import '../../tamra/tamra_strings.dart';
import '../../theme.dart';
import 'tamra_widgets.dart';

/// 첫 칸: 큰 제목 · 브랜드 철학 세 가지 · 맺음말(음주 안내 · 번역 검수 안내).
class BrandTab extends StatelessWidget {
  const BrandTab({super.key, required this.s, required this.goTab});
  final TamraStrings s;
  final ValueChanged<int> goTab;

  @override
  Widget build(BuildContext context) {
    return TamraPage(
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: TamraColors.surface,
              border: Border.all(color: TamraColors.line),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text('● ${s.heroBadge}', style: const TextStyle(fontSize: 13)),
          ),
        ),
        const SizedBox(height: 22),
        const Text(
          'TAMRA JEJU : Myth & Spirits',
          style: TextStyle(color: TamraColors.gold, fontSize: 26, fontStyle: FontStyle.italic, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 4),
        Text('${s.heroTitle1}\n${s.heroTitle2}', style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w900, height: 1.2)),
        const SizedBox(height: 16),
        Text.rich(
          TextSpan(children: [
            for (final (text, bold) in s.heroLeadParts)
              TextSpan(text: text, style: bold ? const TextStyle(color: TamraColors.gold, fontWeight: FontWeight.w700) : null),
          ]),
          style: const TextStyle(color: Color(0xFFC6CEDA), fontSize: 16, height: 1.65),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            GradButton(label: '✦ ${s.ctaOracle}', onPressed: () => goTab(1)),
            OutlinedButton(onPressed: () => goTab(2), child: Text('${s.ctaTour} →')),
          ],
        ),
        const SizedBox(height: 40),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Eyebrow('Brand Philosophy'),
                const SizedBox(height: 6),
                Text(s.philoTitle, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                const SizedBox(height: 16),
                for (var i = 0; i < s.philo.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: TamraBox(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${'①②③'[i]} ${s.philo[i].$1}', style: const TextStyle(color: TamraColors.right, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          Text(s.philo[i].$2, style: const TextStyle(color: TamraColors.muted, fontSize: 14.5)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 32),
        const Divider(),
        const SizedBox(height: 12),
        const Text('TAMRA JEJU : Myth & Spirits', style: TextStyle(fontStyle: FontStyle.italic, fontSize: 18)),
        const SizedBox(height: 6),
        for (final line in [s.footerTag, s.footer1, s.footer2])
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(line, style: const TextStyle(color: TamraColors.muted, fontSize: 13)),
          ),
      ],
    );
  }
}
