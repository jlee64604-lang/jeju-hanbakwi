import 'package:flutter/material.dart';

import '../../controllers/tamra_controller.dart';
import '../../tamra/tamra_content.dart';
import '../../tamra/tamra_planner.dart' as planner;
import '../../tamra/tamra_strings.dart';
import '../../theme.dart';
import 'tamra_widgets.dart';

/// 주신 패스포트: 지금 고른 코스의 세 곳(양조장 · 식당 · 핫플)에 스탬프를 찍습니다(학습용 시뮬레이션).
/// 셋을 다 모으면 배지 · 쿠폰과 "기록서"(스탬프 · 리스트를 한 장에 모은 카드)가 열립니다.
class PassportTab extends StatelessWidget {
  const PassportTab({super.key, required this.c});
  final TamraController c;

  @override
  Widget build(BuildContext context) {
    final s = TamraStrings.of(c.lang);
    final x = c.course.text(c.lang);
    final got = c.currentStamps;
    final titles = [x.spirit, x.food, x.place];
    final n = got.where((v) => v).length;
    return TamraPage(
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: TamraColors.surface,
            borderRadius: BorderRadius.circular(TamraRadius.card),
            border: Border.all(color: TamraColors.gold.withValues(alpha: 0.45)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TamraHeader(eyebrow: 'TAMRA Digital Stamp Tour', title: s.passTitle, lead: s.passLead),
              Text('${c.course.emoji} ${x.deity}', style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(s.collected, style: const TextStyle(color: TamraColors.muted, fontSize: 12)),
              Text('$n / 3 STAMPS', style: const TextStyle(color: TamraColors.gold, fontSize: 28, fontWeight: FontWeight.w900)),
              const SizedBox(height: 12),
              for (var i = 0; i < 3; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _Stamp(kind: s.stampKinds[i], title: titles[i], done: got[i], s: s, onTap: () => c.toggleStamp(i)),
                ),
              if (n == 3) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  decoration: BoxDecoration(gradient: TamraColors.grad, borderRadius: BorderRadius.circular(TamraRadius.small)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.prize, style: const TextStyle(color: Color(0xFF1D1206), fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      Text('🎟️ ${s.coupon}', style: const TextStyle(color: Color(0xFF1D1206), fontSize: 14)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton(onPressed: () => showSouvenir(context, c), child: Text(s.souvenirBtn)),
              ],
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: c.resetStamps,
                  child: Text(s.reset, style: const TextStyle(color: TamraColors.muted, decoration: TextDecoration.underline)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Stamp extends StatelessWidget {
  const _Stamp({required this.kind, required this.title, required this.done, required this.s, required this.onTap});
  final String kind;
  final String title;
  final bool done;
  final TamraStrings s;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: done,
      child: Material(
        color: done ? TamraColors.gold.withValues(alpha: 0.08) : TamraColors.surface2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TamraRadius.small),
          side: BorderSide(color: done ? TamraColors.gold : const Color(0xFF3A4A60)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(TamraRadius.small),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(kind, style: const TextStyle(color: TamraColors.orange, fontSize: 11.5, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(done ? s.stampDone : s.stampTodo, style: const TextStyle(color: TamraColors.muted, fontSize: 12.5)),
                    ],
                  ),
                ),
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: done ? TamraColors.gold : null,
                    border: Border.all(color: done ? TamraColors.gold : const Color(0xFF3A4A60)),
                  ),
                  child: Text(
                    done ? '✓' : 'QR',
                    style: TextStyle(fontSize: done ? 15 : 11, fontWeight: FontWeight.w700, color: done ? TamraColors.onGold : TamraColors.muted),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 기념 기록서: 찍은 스탬프 · 내 탐라 리스트를 세로 카드 한 장으로 보여 줍니다.
/// 웹은 그림 파일로 내려받게 했지만, 앱은 저장용 라이브러리를 더하지 않고 화면 캡처를 안내합니다.
Future<void> showSouvenir(BuildContext context, TamraController c) {
  final s = TamraStrings.of(c.lang);
  final record = planner.stampRecord(c.stamps, tamraCourses, c.lang);
  final list = c.myList;
  final key = c.lang.serverKey;
  final now = DateTime.now();
  const muted = TextStyle(color: TamraColors.muted, fontSize: 14);
  Widget heading(String text) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 6),
        child: Text(text, style: const TextStyle(color: TamraColors.gold, fontWeight: FontWeight.w700, fontSize: 16)),
      );
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(TamraRadius.card), side: const BorderSide(color: TamraColors.line)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(s.souvenirTitle, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            Text(s.souvenirLead, style: muted),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [TamraColors.bg2, TamraColors.bg]),
                border: Border.all(color: TamraColors.gold, width: 2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('TAMRA JEJU : Myth & Spirits', style: TextStyle(color: TamraColors.gold, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Text(s.souvenirTitle, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
                  Text('${now.year}. ${now.month}. ${now.day}.', style: muted),
                  heading('🏮 ${s.souvenirStamps}'),
                  if (record.rows.isEmpty) Text(s.souvenirNone, style: muted),
                  for (final row in record.rows) ...[
                    Text('${row.emoji} ${row.deity}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                    Text(row.visited.map((v) => '✓ $v').join('   '), style: const TextStyle(color: Color(0xFFC6CEDA))),
                    const SizedBox(height: 6),
                  ],
                  heading('★ ${s.souvenirList} (${list.length})'),
                  if (list.isEmpty) Text(s.souvenirNone, style: muted),
                  for (final x in list.take(8))
                    Text('· ${x.name.pick(key)}  — ${s.cats[x.category] ?? ''}', style: const TextStyle(color: Color(0xFFC6CEDA))),
                  if (list.length > 8) Text('+ ${list.length - 8}', style: muted),
                  const Divider(height: 32, color: TamraColors.gold),
                  Text('🎟️ ${s.coupon}', style: const TextStyle(fontSize: 13)),
                  const SizedBox(height: 6),
                  Text(s.footer1, style: const TextStyle(color: TamraColors.muted, fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(s.souvenirSaveHint, style: muted),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: () => Navigator.of(dialogContext).pop(), child: Text(s.close)),
          ],
        ),
      ),
    ),
  );
}
