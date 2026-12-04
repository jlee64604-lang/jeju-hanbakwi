import 'package:flutter/material.dart';

import '../../controllers/ai_quota_controller.dart';
import '../../controllers/tamra_controller.dart';
import '../../controllers/tamra_menu_scan_controller.dart';
import '../../tamra/photo_picker.dart';
import '../../tamra/tamra_content.dart';
import '../../tamra/tamra_strings.dart';
import '../../theme.dart';
import 'menu_scan_panel.dart';
import 'tamra_dialogs.dart';
import 'tamra_widgets.dart';

/// 메뉴 디코더: 기계 번역 오역(몸국 → Body Soup)을 바로잡고, 유래 · 페어링과 주문 카드를 보여 줍니다.
class DecoderTab extends StatelessWidget {
  const DecoderTab({super.key, required this.c, required this.scan, required this.quota, required this.pick});
  final TamraController c;
  final TamraMenuScanController scan;
  final AiQuotaController quota;
  final PhotoPicker pick;

  @override
  Widget build(BuildContext context) {
    final s = TamraStrings.of(c.lang);
    return TamraPage(
      children: [
        TamraHeader(eyebrow: 'Anti-Mistranslation & Mariage Guide', title: s.decTitle, lead: s.decLead),
        Padding(padding: const EdgeInsets.only(bottom: 16), child: MenuScanPanel(c: c, scan: scan, quota: quota, pick: pick)),
        for (final d in tamraDishes)
          Padding(padding: const EdgeInsets.only(bottom: 16), child: _DishCard(dish: d, c: c, s: s)),
      ],
    );
  }
}

class _DishCard extends StatelessWidget {
  const _DishCard({required this.dish, required this.c, required this.s});
  final TamraDish dish;
  final TamraController c;
  final TamraStrings s;

  @override
  Widget build(BuildContext context) {
    final x = dish.text(c.lang);
    const bodyStyle = TextStyle(color: Color(0xFFC3CBD6), fontSize: 14.5, height: 1.6);
    const goldBold = TextStyle(color: TamraColors.gold, fontWeight: FontWeight.w700);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(color: TamraColors.wrong.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(99)),
                  child: Text('✕ “${dish.wrong}” (${s.wrongTag})', style: const TextStyle(color: TamraColors.wrong, fontSize: 12.5, fontWeight: FontWeight.w700)),
                ),
                Text(dish.romanized, style: const TextStyle(color: TamraColors.muted, fontSize: 12.5, fontFamily: 'monospace')),
              ],
            ),
            const SizedBox(height: 8),
            Text(dish.korean, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
            Text('◯ ${x.proper}', style: const TextStyle(color: TamraColors.right, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Text.rich(TextSpan(children: [TextSpan(text: '📖 ${s.storyLabel}: ', style: goldBold), TextSpan(text: x.story)]), style: bodyStyle),
            const SizedBox(height: 10),
            TamraBox(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Text.rich(TextSpan(children: [TextSpan(text: '🍷 ${s.pairLabel}: ', style: goldBold), TextSpan(text: x.pairing)]), style: bodyStyle),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => showPaperCard(
                  context,
                  s: s,
                  lang: c.lang,
                  forText: s.orderFor,
                  order: OrderSpec(korean: dish.korean, unit: orderUnits['food']!),
                  meaning: c.lang == TamraLang.ko ? '' : '${s.orderMeaning(dish.korean)} (${x.proper})',
                ),
                child: Text('🗨️ ${s.orderBtn}'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
