import 'package:flutter/material.dart';

import '../../controllers/tamra_course_controller.dart';
import '../../models/tamra.dart';
import '../../tamra/tamra_planner.dart' as planner;
import '../../tamra/tamra_strings.dart';
import '../../theme.dart';
import 'tamra_widgets.dart';

/// 술 빚는 곳 상세. 투어 · 시음 · 구매는 확인한 근거(출처)와 함께, 확인 못 한 것은 "확인 못 함"으로 둡니다.
typedef CourseLoader = Future<TamraDayCourse> Function(String id, {required String day, String? tour, String? at});

Future<void> showBrewerySheet(BuildContext context, {required TamraBrewery b, required TamraStrings s, String checked = '', CourseLoader? loadCourse}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: TamraColors.surface,
    builder: (_) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.8,
      maxChildSize: 0.95,
      builder: (ctx, scroll) => _BrewerySheet(b: b, s: s, checked: checked, scroll: scroll, loadCourse: loadCourse),
    ),
  );
}

class _BrewerySheet extends StatelessWidget {
  const _BrewerySheet({required this.b, required this.s, required this.checked, required this.scroll, this.loadCourse});
  final TamraBrewery b;
  final TamraStrings s;
  final String checked;
  final ScrollController scroll;
  final CourseLoader? loadCourse;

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
        if (b.tours.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(label('tourHead'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(height: 8),
          for (final tour in b.tours) _TourCard(tour: tour, brewery: b, s: s),
          Text(label('tourNote'), style: const TextStyle(color: TamraColors.muted, fontSize: 12.5, height: 1.5)),
        ],
        if (loadCourse != null && planner.courseAvailable(b)) _CourseBox(brewery: b, s: s, loader: loadCourse!),
        if (b.nearbySpots.isNotEmpty) _Near(label('spots'), b.nearbySpots),
        if (b.nearbyFood.isNotEmpty) _Near(label('food'), b.nearbyFood),
        if (planner.autoNearRows(b).isNotEmpty) _AutoNear(title: label('autoNear'), rows: planner.autoNearRows(b), approx: label('approx'), unit: label('kmUnit'), note: label('autoNote')),
        const SizedBox(height: 10),
        Text('ⓘ ${label('corkage')}', style: const TextStyle(color: TamraColors.muted, fontSize: 12.5, height: 1.5)),
        const SizedBox(height: 10),
        // 미성년자 보호자 관리 · 음주 경고(웹 상세 창의 .b-warn 과 같은 문구). 술을 팔지 않아 입장 팝업 대신 안내 상자로 둠
        Container(
          key: const Key('brewery-warn'),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: TamraColors.gold.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(TamraRadius.small),
            border: Border.all(color: TamraColors.gold.withValues(alpha: 0.35)),
          ),
          child: Text('🔞 ${label('minor')}\n🚫 ${label('drink')}', style: const TextStyle(fontSize: 12.5, height: 1.6)),
        ),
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

/// 서버가 DB 관광지에서 거리순으로 붙여 준 "근처 더 보기". 손 조사 목록 아래에 놓고, 직선 거리라는 안내를 붙입니다.
class _AutoNear extends StatelessWidget {
  const _AutoNear({required this.title, required this.rows, required this.approx, required this.unit, required this.note});
  final String title, approx, unit, note;
  final List<TamraBreweryAutoNear> rows;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          for (final n in rows)
            Text('· ${n.name} — ${n.approx ? approx : ''}${planner.kmNumber(n.distanceKm)}$unit', key: Key('auto-near-${n.spotId}'), style: const TextStyle(height: 1.5)),
          const SizedBox(height: 2),
          Text(note, style: const TextStyle(color: TamraColors.muted, fontSize: 12.5, height: 1.5)),
        ]),
      );
}

/// 투어 · 체험 한 가지. 요금 · 시간은 값이 없으면 "예약 페이지에서 확인", 예약 단추는 https 주소로 연결만 합니다.
class _TourCard extends StatelessWidget {
  const _TourCard({required this.tour, required this.brewery, required this.s});
  final TamraBreweryTour tour;
  final TamraBrewery brewery;
  final TamraStrings s;

  @override
  Widget build(BuildContext context) {
    final t = s.brewSheet;
    final url = planner.tourBookingUrl(tour);
    final mail = planner.tourMailto(tour, brewery);
    return Container(
      key: Key('tour-${tour.id}'),
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: TamraColors.bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: TamraColors.line),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tour.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
        const SizedBox(height: 6),
        for (final row in planner.tourRows(tour))
          Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 56, child: Text(t[row.key] ?? '', style: const TextStyle(color: TamraColors.muted, fontSize: 12.5))),
              Expanded(
                child: Text(
                  row.value ?? t['ask']!,
                  style: TextStyle(fontSize: 12.5, height: 1.4, color: row.value == null ? TamraColors.muted : null),
                ),
              ),
            ]),
          ),
        if (tour.note.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 3), child: Text(tour.note, style: const TextStyle(color: TamraColors.muted, fontSize: 12.5, height: 1.5))),
        if (url != null || mail != null) ...[
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            if (url != null) FilledButton(onPressed: () => openExternal(url), child: Text('${tour.bookingLabel ?? t['ask']} ↗')),
            if (mail != null) OutlinedButton(onPressed: () => openExternal(mail), child: Text(t['mail']!)),
          ]),
        ],
        const SizedBox(height: 6),
        Row(children: [
          Text('${s.brewChecked(tour.checked)} · ', style: const TextStyle(color: TamraColors.muted, fontSize: 12)),
          InkWell(
            onTap: () => openExternal(Uri.parse(tour.source)),
            child: Text('${t['source']} ↗', style: const TextStyle(color: TamraColors.light, fontSize: 12, decoration: TextDecoration.underline)),
          ),
        ]),
      ]),
    );
  }
}

/// 하루 코스: 요일 · 투어를 고르면 서버가 투어 시각에 맞춰 짠 시간표를 보여 줍니다.
class _CourseBox extends StatefulWidget {
  const _CourseBox({required this.brewery, required this.s, required this.loader});
  final TamraBrewery brewery;
  final TamraStrings s;
  final CourseLoader loader;
  @override
  State<_CourseBox> createState() => _CourseBoxState();
}

class _CourseBoxState extends State<_CourseBox> {
  late final TamraCourseController c = TamraCourseController(brewery: widget.brewery, loader: widget.loader);

  @override
  void dispose() { c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final t = widget.s.brewSheet;
    String l(String k) => t[k] ?? '';
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final starts = c.pickedTour?.starts ?? const <String>[];
        return Padding(
          key: const Key('course-box'),
          padding: const EdgeInsets.only(top: 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l('courseHead'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
            const SizedBox(height: 4),
            Text(l('courseLead'), style: const TextStyle(color: TamraColors.muted, fontSize: 12.5, height: 1.5)),
            const SizedBox(height: 8),
            // 요일 7개는 한 줄에 맞춥니다(영어 Mon · Tue 도 들어가게 칩 안쪽 여백을 줄임)
            Row(children: [
              for (final d in planner.courseDays)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: ChoiceChip(
                      key: Key('course-day-$d'),
                      label: SizedBox(width: double.infinity, child: Text(l('d_$d'), textAlign: TextAlign.center)),
                      labelPadding: EdgeInsets.zero,
                      padding: EdgeInsets.zero,
                      showCheckmark: false,
                      selected: c.day == d,
                      onSelected: (_) => c.pickDay(d),
                    ),
                  ),
                ),
            ]),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
              DropdownButton<String>(
                key: const Key('course-tour'),
                value: c.tour,
                items: [
                  DropdownMenuItem(value: '', child: Text(l('courseNoTour'))),
                  for (final x in c.tours) DropdownMenuItem(value: x.id, child: Text(x.name)),
                ],
                onChanged: (v) => c.pickTour(v ?? ''),
              ),
              if (starts.length > 1)
                DropdownButton<String>(
                  key: const Key('course-at'),
                  value: c.at.isNotEmpty ? c.at : starts.first,
                  items: [for (final x in starts) DropdownMenuItem(value: x, child: Text(x))],
                  onChanged: (v) => c.pickAt(v ?? ''),
                ),
              FilledButton(key: const Key('course-go'), onPressed: c.load, child: Text(l('courseGo'))),
            ]),
            const SizedBox(height: 8),
            _result(l),
          ]),
        );
      },
    );
  }

  Widget _result(String Function(String) l) {
    switch (c.status) {
      case CourseStatus.idle:
        return const SizedBox.shrink();
      case CourseStatus.loading:
        return Text(l('courseLoading'), style: const TextStyle(color: TamraColors.muted));
      case CourseStatus.error:
        return Text(l('courseErr'), style: const TextStyle(color: TamraColors.wrong));
      case CourseStatus.done:
        final r = c.course!;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (r.steps.isEmpty) Text(l('courseEmpty'), style: const TextStyle(color: TamraColors.muted)),
          for (final x in r.steps)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: TamraColors.bg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: x.kind == 'tour' ? TamraColors.light : TamraColors.line),
              ),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(
                  width: 56,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(x.start, style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text('~${x.end}', style: const TextStyle(color: TamraColors.muted, fontSize: 12)),
                  ]),
                ),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${l('ck_${x.kind}')} · ${x.name}', style: const TextStyle(fontWeight: FontWeight.w700, height: 1.4)),
                    if (x.travelMin != null) Text(l('courseTravel').replaceAll('{n}', '${x.travelMin}'), style: const TextStyle(color: TamraColors.muted, fontSize: 12)),
                    if (x.note.isNotEmpty) Text(x.note, style: const TextStyle(color: TamraColors.muted, fontSize: 12, height: 1.4)),
                  ]),
                ),
              ]),
            ),
          if (r.omitted.isNotEmpty)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text('${l('courseOmit')} (${r.omitted.length})', style: const TextStyle(fontSize: 13)),
              children: [for (final o in r.omitted) Align(alignment: Alignment.centerLeft, child: Text('· ${o.name} — ${o.reason}', style: const TextStyle(fontSize: 12.5, height: 1.5)))],
            ),
          Text(l('courseEstimate'), style: const TextStyle(color: TamraColors.muted, fontSize: 12.5, height: 1.5)),
        ]);
    }
  }
}
