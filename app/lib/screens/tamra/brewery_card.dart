import 'package:flutter/material.dart';

import '../../models/tamra.dart';
import '../../tamra/tamra_planner.dart' as planner;
import '../../tamra/tamra_strings.dart';
import '../../theme.dart';
import 'brewery_sheet.dart';

const _kindEmoji = {
  'traditional': '🍶',
  'soju': '🥃',
  'beer': '🍺',
  'fruit': '🍊',
  'wine': '🍷',
};

/// 술 빚는 곳 한 곳의 압축 카드. 딱지는 "📍 장소 이름 · 술 종류"(예: 📍 와이너리 · 와인)라서
/// 다른 관광지처럼 장소이면서 어떤 술을 빚는지가 한눈에 보입니다.
class BreweryCard extends StatelessWidget {
  const BreweryCard({
    super.key,
    required this.b,
    required this.s,
    this.checked = '',
    this.loadCourse,
  });
  final CourseLoader? loadCourse; // 하루 코스를 부르는 함수(없으면 코스 상자를 숨김)
  final String checked; // 확인한 날(상세 시트에 보임)
  final TamraBrewery b;
  final TamraStrings s;

  @override
  Widget build(BuildContext context) {
    final color = TamraColors.kind(b.kind);
    final place = s.placeTypes[planner.placeType(b.kind)] ?? '';
    final kind = s.kinds[b.kind] ?? b.kind;
    // 압축 카드: 큰 그림칸 대신 작은 그림 타일 + 이름 · 대표 술 · 딱지 · 투어/시음/구매. 누르면 상세 시트가 열립니다.
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showBrewerySheet(context, b: b, s: s, checked: checked, loadCourse: loadCourse),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                key: const Key('brewery-tile'),
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      color.withValues(alpha: 0.28),
                      const Color(0xFF1A2230),
                    ],
                  ),
                ),
                child: Text(
                  _kindEmoji[b.kind] ?? '🍶',
                  style: const TextStyle(fontSize: 28, height: 1),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      b.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: b.highlightName,
                            style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          TextSpan(
                            text: ' · ${b.area}',
                            style: const TextStyle(color: TamraColors.muted),
                          ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _Pill(text: '📍 $place · $kind', color: color),
                        _Pill(
                          text: s.brewStatus[b.status] ?? b.status,
                          color: _statusColor(b.status),
                        ),
                        _FactMark(fact: b.tour, label: s.brewFacts['tour']!),
                        _FactMark(
                          fact: b.tasting,
                          label: s.brewFacts['tasting']!,
                        ),
                        _FactMark(fact: b.buy, label: s.brewFacts['buy']!),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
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
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: const Color(0xC70D1219),
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700),
    ),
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        '$sign $label',
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
