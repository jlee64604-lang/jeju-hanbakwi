import 'package:flutter/material.dart';

import '../../models/tamra.dart';
import '../../tamra/tamra_planner.dart' as planner;
import '../../tamra/tamra_strings.dart';
import '../../theme.dart';
import 'brewery_sheet.dart';

const _kindEmoji = {'traditional': '🍶', 'soju': '🥃', 'beer': '🍺', 'fruit': '🍊', 'wine': '🍷'};

/// 술 빚는 곳 한 곳의 카드. 왼쪽 위 딱지는 "📍 장소 이름 · 술 종류"(예: 📍 와이너리 · 와인)라서
/// 다른 관광지처럼 장소이면서 어떤 술을 빚는지가 한눈에 보입니다.
class BreweryCard extends StatelessWidget {
  const BreweryCard({super.key, required this.b, required this.s, this.checked = ''});
  final String checked; // 확인한 날(상세 시트에 보임)
  final TamraBrewery b;
  final TamraStrings s;

  @override
  Widget build(BuildContext context) {
    final color = TamraColors.kind(b.kind);
    final place = s.placeTypes[planner.placeType(b.kind)] ?? '';
    final kind = s.kinds[b.kind] ?? b.kind;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showBrewerySheet(context, b: b, s: s, checked: checked),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 16 / 8,
            child: Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [color.withValues(alpha: 0.28), const Color(0xFF1A2230)],
                    ),
                  ),
                ),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_kindEmoji[b.kind] ?? '🍶', style: const TextStyle(fontSize: 40, height: 1)),
                      const SizedBox(height: 6),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          b.highlightName,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: color, fontSize: 21, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
                // 폰이 좁아도 두 딱지가 겹치지 않게 한 줄에 놓고, 긴 쪽(장소 · 술 종류)만 줄입니다.
                Positioned(
                  left: 10,
                  right: 10,
                  top: 10,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(child: _Pill(text: '📍 $place · $kind', color: color)),
                      const SizedBox(width: 8),
                      _Pill(text: s.brewStatus[b.status] ?? b.status, color: _statusColor(b.status)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(b.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(b.area, style: const TextStyle(color: TamraColors.muted, fontSize: 12.5)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 6, children: [
                  _FactMark(fact: b.tour, label: s.brewFacts['tour']!),
                  _FactMark(fact: b.tasting, label: s.brewFacts['tasting']!),
                  _FactMark(fact: b.buy, label: s.brewFacts['buy']!),
                ]),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }

  Color _statusColor(String status) => switch (status) {
    'open' => TamraColors.light,
    'private' => TamraColors.wrong,
    _ => TamraColors.clear,
  };
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(color: const Color(0xC70D1219), borderRadius: BorderRadius.circular(99)),
        child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w700)),
      );
}

/// 투어 · 시음 · 구매 한 칸. ✓ 가능 · ✕ 안 함 · ⏳ 확인 못 함(추측해 채우지 않음).
class _FactMark extends StatelessWidget {
  const _FactMark({required this.fact, required this.label});
  final TamraBreweryFact fact;
  final String label;

  @override
  Widget build(BuildContext context) {
    final state = planner.factState(fact);
    final (sign, color) = switch (state) {
      'yes' => ('✓', TamraColors.light),
      'no' => ('✕', TamraColors.wrong),
      _ => ('⏳', TamraColors.muted),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text('$sign $label', style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700)),
    );
  }
}
