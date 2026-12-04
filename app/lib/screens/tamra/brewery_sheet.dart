import 'package:flutter/material.dart';

import '../../models/tamra.dart';
import '../../tamra/tamra_planner.dart' as planner;
import '../../tamra/tamra_strings.dart';
import '../../theme.dart';
import 'tamra_widgets.dart';

/// 술 빚는 곳 상세. 투어 · 시음 · 구매는 확인한 근거(출처)와 함께, 확인 못 한 것은 "확인 못 함"으로 둡니다.
Future<void> showBrewerySheet(BuildContext context, {required TamraBrewery b, required TamraStrings s, String checked = ''}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: TamraColors.surface,
    builder: (_) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.8,
      maxChildSize: 0.95,
      builder: (ctx, scroll) => _BrewerySheet(b: b, s: s, checked: checked, scroll: scroll),
    ),
  );
}

class _BrewerySheet extends StatelessWidget {
  const _BrewerySheet({required this.b, required this.s, required this.checked, required this.scroll});
  final TamraBrewery b;
  final TamraStrings s;
  final String checked;
  final ScrollController scroll;

  @override
  Widget build(BuildContext context) {
    final place = s.placeTypes[planner.placeType(b.kind)] ?? '';
    final kind = s.kinds[b.kind] ?? b.kind;
    final color = TamraColors.kind(b.kind);
    final t = s.brewSheet;
    String label(String k) => t[k] ?? '';
    final mapQuery = Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': b.address.isNotEmpty ? b.address : b.name});
    return ListView(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      children: [
        Text('📍 $place · $kind', style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 13)),
        const SizedBox(height: 4),
        Text(b.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        Text('${s.brewStatus[b.status] ?? b.status} · ${b.area}', style: const TextStyle(color: TamraColors.muted, fontSize: 13)),
        const SizedBox(height: 10),
        Text('${b.highlightName} — ${b.highlightNote}', style: TextStyle(color: color, fontWeight: FontWeight.w700)),
        if (b.summary.isNotEmpty) ...[const SizedBox(height: 8), Text(b.summary, style: const TextStyle(height: 1.6))],
        const SizedBox(height: 14),
        for (final k in ['tour', 'tasting', 'buy']) _Fact(label: s.brewFacts[k]!, fact: _fact(k), unknown: label('unknown')),
        const SizedBox(height: 10),
        if (b.address.isNotEmpty) _Line(label('address'), b.address),
        if (b.tel.isNotEmpty) _Line(label('tel'), b.tel),
        if (b.hours.isNotEmpty) _Line(label('hours'), b.hours),
        if (b.nearbySpots.isNotEmpty) _Near(label('spots'), b.nearbySpots),
        if (b.nearbyFood.isNotEmpty) _Near(label('food'), b.nearbyFood),
        const SizedBox(height: 10),
        Text('ⓘ ${label('corkage')}', style: const TextStyle(color: TamraColors.muted, fontSize: 12.5, height: 1.5)),
        if (b.sources.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(label('sources'), style: const TextStyle(fontWeight: FontWeight.w700)),
          for (final l in b.sources)
            InkWell(
              onTap: () => openExternal(Uri.parse(l.url)),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text('${l.label} ↗', style: const TextStyle(color: TamraColors.light, decoration: TextDecoration.underline)),
              ),
            ),
        ],
        if (checked.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(s.brewChecked(checked), style: const TextStyle(color: TamraColors.muted, fontSize: 12.5))),
        Padding(padding: const EdgeInsets.only(top: 8), child: Text(label('koOnly'), style: const TextStyle(color: TamraColors.muted, fontSize: 12.5))),
        const SizedBox(height: 12),
        NoDriveNote(text: s.noDrive),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: FilledButton(onPressed: () => openExternal(mapQuery), child: Text('📍 ${label('map')}'))),
          const SizedBox(width: 10),
          OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: Text(label('close'))),
        ]),
      ],
    );
  }

  TamraBreweryFact _fact(String k) => switch (k) { 'tour' => b.tour, 'tasting' => b.tasting, _ => b.buy };
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.fact, required this.unknown});
  final String label;
  final TamraBreweryFact fact;
  final String unknown;

  @override
  Widget build(BuildContext context) {
    final state = planner.factState(fact);
    final sign = switch (state) { 'yes' => '✓', 'no' => '✕', _ => '⏳' };
    final color = switch (state) { 'yes' => TamraColors.light, 'no' => TamraColors.wrong, _ => TamraColors.muted };
    final text = fact.text.isNotEmpty ? fact.text : (state == 'unknown' ? unknown : '');
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 74, child: Text('$sign $label', style: TextStyle(color: color, fontWeight: FontWeight.w700))),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(text, style: const TextStyle(height: 1.5)),
            if (fact.source != null && fact.source!.isNotEmpty)
              InkWell(
                onTap: () => openExternal(Uri.parse(fact.source!)),
                child: const Text('출처 ↗', style: TextStyle(color: TamraColors.light, fontSize: 12.5, decoration: TextDecoration.underline)),
              ),
          ]),
        ),
      ]),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value);
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text.rich(TextSpan(children: [
          TextSpan(text: '$label  ', style: const TextStyle(color: TamraColors.muted)),
          TextSpan(text: value),
        ]), style: const TextStyle(height: 1.5)),
      );
}

class _Near extends StatelessWidget {
  const _Near(this.title, this.items);
  final String title;
  final List<TamraBreweryNear> items;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          for (final n in items) Text('· ${n.name}${n.note.isNotEmpty ? ' — ${n.note}' : ''}', style: const TextStyle(height: 1.5)),
        ]),
      );
}
