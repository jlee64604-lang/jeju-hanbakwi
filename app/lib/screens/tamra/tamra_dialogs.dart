import 'package:flutter/material.dart';

import '../../controllers/tamra_controller.dart';
import '../../tamra/tamra_content.dart';
import '../../tamra/tamra_planner.dart' as planner;
import '../../tamra/tamra_strings.dart';
import '../../theme.dart';
import 'tamra_widgets.dart';

/// 주문 카드일 때만 넘기는 값. 큰 글씨는 직원이 읽으므로 이름 · 단위는 언제나 한국어입니다.
class OrderSpec {
  const OrderSpec({required this.korean, required this.unit});
  final String korean;
  final String unit;
}

/// 기사님 · 직원에게 크게 보여 주는 밝은 카드. [order] 가 있으면 수량(1 ~ 9)과 재료 · 도수 안내가 붙습니다.
Future<void> showPaperCard(
  BuildContext context, {
  required TamraStrings s,
  required TamraLang lang,
  required String forText,
  String big = '',
  String meaning = '',
  OrderSpec? order,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _PaperCard(s: s, lang: lang, forText: forText, big: big, meaning: meaning, order: order),
  );
}

class _PaperCard extends StatefulWidget {
  const _PaperCard({required this.s, required this.lang, required this.forText, required this.big, required this.meaning, this.order});
  final TamraStrings s;
  final TamraLang lang;
  final String forText;
  final String big;
  final String meaning;
  final OrderSpec? order;

  @override
  State<_PaperCard> createState() => _PaperCardState();
}

class _PaperCardState extends State<_PaperCard> {
  int qty = 1;

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final big = order == null ? widget.big : planner.orderLine(order.korean, qty, order.unit);
    const dark = Color(0xFF111111);
    return Dialog(
      backgroundColor: TamraColors.paper,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(TamraRadius.card)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 28, 22, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.forText, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF6B5F4F), fontSize: 15)),
            const SizedBox(height: 12),
            Text(big, textAlign: TextAlign.center, style: const TextStyle(color: dark, fontSize: 34, fontWeight: FontWeight.w900, height: 1.35)),
            const SizedBox(height: 16),
            if (order != null) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _QtyButton(label: '−', onTap: () => setState(() => qty = planner.clampQty(qty - 1))),
                  SizedBox(width: 72, child: Text('$qty', textAlign: TextAlign.center, style: const TextStyle(color: dark, fontSize: 28, fontWeight: FontWeight.w700))),
                  _QtyButton(label: '+', onTap: () => setState(() => qty = planner.clampQty(qty + 1))),
                ],
              ),
              const SizedBox(height: 16),
            ],
            if (widget.meaning.isNotEmpty) ...[
              Text(widget.meaning, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF4B4237), fontSize: 15)),
              const SizedBox(height: 16),
            ],
            if (order != null) _OrderNotes(korean: order.korean, s: widget.s, lang: widget.lang),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: dark, foregroundColor: Colors.white, shape: const StadiumBorder()),
              onPressed: () => Navigator.of(context).pop(),
              child: Text(widget.s.close),
            ),
          ],
        ),
      ),
    );
  }
}

class _QtyButton extends StatelessWidget {
  const _QtyButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 48,
        height: 48,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.zero,
            shape: const CircleBorder(),
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF111111),
            side: const BorderSide(color: Color(0xFF111111), width: 2),
          ),
          onPressed: onTap,
          child: Text(label, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
        ),
      );
}

/// 주문 카드의 재료 · 도수 칩. 표(orderNotes)에 없는 이름이면 아무것도 붙이지 않습니다.
class _OrderNotes extends StatelessWidget {
  const _OrderNotes({required this.korean, required this.s, required this.lang});
  final String korean;
  final TamraStrings s;
  final TamraLang lang;

  @override
  Widget build(BuildContext context) {
    final note = orderNotes[korean];
    if (note == null) return const SizedBox.shrink();
    final chips = [
      for (final k in note.ing) s.ingLabel(k),
      if (note.pairAbv != null) s.ingAlcohol(note.pairAbv!),
      if (note.abv != null) s.ingAbv(note.abv!),
    ];
    const noteStyle = TextStyle(fontSize: 12.5, color: Color(0xFF6B5F4F));
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final c in chips)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(99), border: Border.all(color: const Color(0xFFD8CBB5))),
                  child: Text(c, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Color(0xFF3B3227))),
                ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(ingStaffKo, textAlign: TextAlign.center, style: noteStyle),
          if (lang != TamraLang.ko) Text(s.ingNote, textAlign: TextAlign.center, style: noteStyle),
        ],
      ),
    );
  }
}

/// 라스트 마일 길찾기 카드: 버스에서 내린 뒤 걷는 길 3단계 + 택시 기사님용 문장 + 지도.
Future<void> showLastMile(BuildContext context, TamraController c) {
  final s = TamraStrings.of(c.lang);
  final course = c.course;
  final x = course.text(c.lang);
  final ko = c.lang == TamraLang.ko;
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(TamraRadius.card), side: const BorderSide(color: TamraColors.line)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(s.lmTitle, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            Text('${x.deity} · ${s.walk}', style: const TextStyle(color: TamraColors.muted)),
            const SizedBox(height: 16),
            for (var i = 0; i < x.steps.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: TamraBox(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(gradient: TamraColors.grad, borderRadius: BorderRadius.circular(10)),
                        alignment: Alignment.center,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('${i + 1}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFF1D1206))),
                            Text(s.photoSoon, style: const TextStyle(fontSize: 9, color: Color(0x99000000))),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(x.steps[i]),
                            if (!ko) Text(course.stepsKo[i], style: const TextStyle(fontSize: 12.5, color: TamraColors.muted)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            TamraBox(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.taxiTitle, style: const TextStyle(color: TamraColors.gold, fontSize: 13, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(course.taxi, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  if (!ko && x.taxiMeaning != null) Text(x.taxiMeaning!, style: const TextStyle(color: TamraColors.muted, fontSize: 14)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                GradButton(
                  label: s.taxiBtn,
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                    showPaperCard(
                      context,
                      s: s,
                      lang: c.lang,
                      forText: s.taxiFor,
                      big: course.taxi,
                      meaning: ko ? '' : '${s.meaningLabel}: ${x.taxiMeaning ?? ''}',
                    );
                  },
                ),
                OutlinedButton(onPressed: () => openExternal(planner.searchUrl(course.mapQuery)), child: Text('${s.mapBtn} ↗')),
                OutlinedButton(onPressed: () => Navigator.of(dialogContext).pop(), child: Text(s.close)),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
