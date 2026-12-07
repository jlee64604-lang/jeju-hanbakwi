import 'package:flutter/material.dart';

import '../../controllers/tamra_archive_controller.dart';
import '../../controllers/tamra_controller.dart';
import '../../models/tamra.dart';
import '../../tamra/tamra_content.dart';
import '../../tamra/tamra_planner.dart' as planner;
import '../../tamra/tamra_strings.dart';
import '../../theme.dart';
import 'brewery_card.dart';
import 'tamra_map_screen.dart';
import 'tamra_widgets.dart';

/// 탐라 아카이브: 서버(GET /tamra/items)의 신화 · 술 · 음식 · 장소를 분류 · 코스 · 날씨로 골라 봅니다.
/// 카드의 "☆ 담기"는 내 탐라 리스트(기기에 저장)로 갑니다.
class ArchiveTab extends StatefulWidget {
  const ArchiveTab({super.key, required this.c, required this.archive, required this.goTab});
  final TamraController c;
  final TamraArchiveController archive;
  final ValueChanged<int> goTab;

  @override
  State<ArchiveTab> createState() => _ArchiveTabState();
}

class _ArchiveTabState extends State<ArchiveTab> {
  final Map<String, GlobalKey> _cardKeys = {};
  String? _flashId; // 함께 보기로 옮겨 온 카드를 잠깐 금색 테두리로

  final GlobalKey _brewTop = GlobalKey(); // 술 빚는 곳 목록의 맨 위
  final GlobalKey _itemsTop = GlobalKey(); // 샘플 카드 목록의 맨 위

  GlobalKey _keyOf(String id) => _cardKeys.putIfAbsent(id, GlobalKey.new);

  /// 쪽을 넘긴 뒤 다시 그린 다음 프레임에, 그 목록의 맨 위가 화면 위쪽에 오게 옮깁니다.
  void _toTop(GlobalKey anchor) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = anchor.currentContext;
      if (ctx != null) Scrollable.ensureVisible(ctx, alignment: 0, duration: const Duration(milliseconds: 250));
    });
  }

  Future<void> _goto(String id) async {
    await widget.archive.reveal(id);
    if (!mounted) return;
    setState(() => _flashId = id);
    // 다시 그린 다음 프레임에 그 카드가 보이게 옮깁니다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _cardKeys[id]?.currentContext;
      if (ctx != null) Scrollable.ensureVisible(ctx, alignment: 0.3, duration: const Duration(milliseconds: 300));
    });
    Future.delayed(const Duration(milliseconds: 1600), () {
      if (mounted && _flashId == id) setState(() => _flashId = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final a = widget.archive;
    final s = TamraStrings.of(c.lang);
    final weatherTone = {'rain': TamraColors.rain, 'wind': TamraColors.wind, 'clear': TamraColors.clear};
    return TamraPage(
      children: [
        TamraHeader(eyebrow: 'TAMRA Archive · Live from API', title: s.archiveTitle, lead: s.archiveLead),
        // 웹 아카이브의 "🗺️ 3D 지도로 보기"와 같은 자리: 누르면 3D 지도 화면
        Align(
          alignment: Alignment.centerLeft,
          child: TamraFilter(
            label: s.mapText['link']!,
            selected: false,
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => TamraMapScreen(lang: c.lang))),
          ),
        ),
        _FilterRow(children: [
          TamraFilter(label: s.catAll, selected: a.category.isEmpty, onTap: () => a.setCategory('')),
          TamraFilter(label: s.catMaker, selected: a.category == 'maker', onTap: () => a.setCategory('maker')),
          for (final e in s.cats.entries)
            if (e.key != 'spirit') TamraFilter(label: e.value, selected: a.category == e.key, onTap: () => a.setCategory(e.key)),
        ]),
        // 양조장을 고르면 술 종류로 한 번 더 거릅니다(와이너리 · 브루어리는 카드 딱지에 적힘).
        if (a.category == 'maker')
          _FilterRow(children: [
            for (final e in s.subCats.entries) TamraFilter(label: e.value, selected: a.sub == e.key, onTap: () => a.setSub(e.key)),
          ]),
        _FilterRow(children: [
          TamraFilter(label: s.courseAll, selected: a.course.isEmpty, onTap: () => a.setCourse('')),
          for (final course in tamraCourses)
            TamraFilter(
              label: '${course.emoji} ${course.text(c.lang).deity}',
              selected: a.course == course.id,
              onTap: () => a.setCourse(course.id),
            ),
        ]),
        Text(s.weatherHint, style: const TextStyle(color: TamraColors.muted, fontSize: 12)),
        const SizedBox(height: 6),
        _FilterRow(children: [
          TamraFilter(label: s.weatherAll, selected: a.weather.isEmpty, onTap: () => a.setWeather('')),
          for (final e in s.weathers.entries)
            TamraFilter(label: e.value, selected: a.weather == e.key, tone: weatherTone[e.key], onTap: () => a.setWeather(e.key)),
        ]),
        if (a.status == ArchiveStatus.done && a.notice.isNotEmpty && a.view.fetchCategory != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'ⓘ ${a.notice} · ${s.count(a.items.length)}${a.hasGuide ? ' · ${s.guideNote}' : ''}',
              style: const TextStyle(color: TamraColors.muted, fontSize: 12.5),
            ),
          ),
        const SizedBox(height: 8),
        ..._breweries(a, s),
        ..._body(a, c, s),
      ],
    );
  }

  /// 술 빚는 곳 묶음(서버 GET /tamra/breweries). 술과 무관한 분류면 숨기고, 양조장 자료는 한국어로만 적혀 있습니다.
  List<Widget> _breweries(TamraArchiveController a, TamraStrings s) {
    if (!a.showsBreweries) return const [];
    final shown = a.shownBreweries;
    final head = Padding(
      key: _brewTop,
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(s.brewHead, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
    );
    switch (a.breweryStatus) {
      case ArchiveStatus.loading:
        return [head, TamraStateBox(message: s.loading)];
      case ArchiveStatus.error:
        return [
          head,
          TamraStateBox(
            message: '${s.loadError} (${a.breweryError})',
            error: true,
            action: OutlinedButton(onPressed: a.loadBreweries, child: Text(s.retryLoad)),
          ),
        ];
      case ArchiveStatus.done:
        if (shown.isEmpty) return const []; // 이 코스에 양조장이 없으면 묶음 없이 샘플만
        return [
          head,
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              'ⓘ ${a.breweryNotice} · ${s.brewChecked(a.breweryChecked)}',
              style: const TextStyle(color: TamraColors.muted, fontSize: 12.5),
            ),
          ),
          for (final b in a.visibleBreweries) Padding(padding: const EdgeInsets.only(bottom: 14), child: BreweryCard(b: b, s: s, checked: a.breweryChecked)),
          _Pager(
            keyPrefix: 'brewery',
            page: a.breweryPage,
            pages: a.breweryPages,
            s: s,
            onPage: (p) {
              a.goBreweryPage(p);
              _toTop(_brewTop);
            },
          ),
          if (a.view.fetchCategory != null) // 샘플 없는 하위 분류면 제목도 숨김
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 8),
            child: Text(s.sampleHead, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          ),
        ];
    }
  }

  List<Widget> _body(TamraArchiveController a, TamraController c, TamraStrings s) {
    switch (a.status) {
      case ArchiveStatus.loading:
        return [TamraStateBox(message: s.loading)];
      case ArchiveStatus.error:
        return [
          TamraStateBox(
            message: '${s.loadError} (${a.error})',
            error: true,
            action: OutlinedButton(onPressed: a.load, child: Text(s.retryLoad)),
          ),
        ];
      case ArchiveStatus.done:
        if (a.view.fetchCategory == null) return const []; // 샘플 없는 하위 분류: 양조장 카드만
        if (a.items.isEmpty) return [TamraStateBox(message: s.empty)];
        return [
          SizedBox.shrink(key: _itemsTop),
          for (final item in a.visibleItems)
            Padding(
              key: _keyOf(item.id),
              padding: const EdgeInsets.only(bottom: 14),
              child: _ArchiveCard(
                item: item,
                c: c,
                s: s,
                index: a.index,
                flash: _flashId == item.id,
                onGoto: _goto,
                onCourse: (id) {
                  c.selectCourse(id);
                  widget.goTab(2);
                },
              ),
            ),
          _Pager(
            keyPrefix: 'archive',
            page: a.itemPage,
            pages: a.itemPages,
            s: s,
            onPage: (p) {
              a.goItemPage(p);
              _toTop(_itemsTop);
            },
          ),
        ];
    }
  }
}

/// 목록 아래의 "더보기" 단추. 누르면 6건씩 더 보입니다.
/// 쪽 번호 줄: `<  1 2 3 … n  >  >>`. 작은 주황 글씨, 지금 쪽만 주황 바탕. 한 쪽뿐이면 그리지 않습니다.
class _Pager extends StatelessWidget {
  const _Pager({required this.keyPrefix, required this.page, required this.pages, required this.s, required this.onPage});
  final String keyPrefix; // 테스트용 키: '<keyPrefix>-page-3' · '<keyPrefix>-prev' · '-next' · '-last'
  final int page;
  final int pages;
  final TamraStrings s;
  final ValueChanged<int> onPage;

  Widget _cell({Key? key, required String text, required String label, required bool on, required VoidCallback? onTap}) {
    final enabled = onTap != null;
    return Semantics(
      label: label,
      button: true,
      selected: on,
      excludeSemantics: true,
      child: InkWell(
        key: key,
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(color: on ? TamraColors.orange : null, borderRadius: BorderRadius.circular(8)),
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: on ? TamraColors.bg : (enabled ? TamraColors.orange : TamraColors.muted.withValues(alpha: 0.4)),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (pages <= 1) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 14),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _cell(key: Key('$keyPrefix-prev'), text: '<', label: s.prevPage, on: false, onTap: page > 1 ? () => onPage(page - 1) : null),
          for (final n in planner.pageNumbers(page, pages))
            if (n == null)
              const Padding(padding: EdgeInsets.symmetric(horizontal: 2), child: Text('…', style: TextStyle(fontSize: 12, color: TamraColors.muted)))
            else
              _cell(key: Key('$keyPrefix-page-$n'), text: '$n', label: s.pageLabel(n), on: n == page, onTap: n == page ? null : () => onPage(n)),
          _cell(key: Key('$keyPrefix-next'), text: '>', label: s.nextPage, on: false, onTap: page < pages ? () => onPage(page + 1) : null),
          _cell(key: Key('$keyPrefix-last'), text: '>>', label: s.lastPage, on: false, onTap: page < pages ? () => onPage(pages) : null),
        ],
      ),
    );
  }
}

class _FilterRow extends StatelessWidget {
  const _FilterRow({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [for (final w in children) Padding(padding: const EdgeInsets.only(right: 8), child: w)]),
        ),
      );
}

class _ArchiveCard extends StatelessWidget {
  const _ArchiveCard({
    required this.item,
    required this.c,
    required this.s,
    required this.index,
    required this.flash,
    required this.onGoto,
    required this.onCourse,
  });
  final TamraItem item;
  final TamraController c;
  final TamraStrings s;
  final Map<String, TamraItem> index;
  final bool flash;
  final ValueChanged<String> onGoto;
  final ValueChanged<String> onCourse;

  @override
  Widget build(BuildContext context) {
    final key = c.lang.serverKey;
    final name = item.name.pick(key);
    final course = courseById(item.course);
    final saved = c.isSaved(item.id);
    final related = planner.relatedItems(item, index);
    const metaStyle = TextStyle(color: TamraColors.muted, fontSize: 11.5);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(TamraRadius.card + 3),
        border: Border.all(color: flash ? TamraColors.gold : Colors.transparent, width: 3),
      ),
      child: Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF2A3546), Color(0xFF1A2230)]))),
                  if (item.image != null)
                    Image.network(item.image!.url, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox.shrink()),
                  Positioned(left: 10, top: 10, child: _Pill(text: s.cats[item.category] ?? item.category)),
                  Positioned(
                    right: 10,
                    top: 10,
                    child: Semantics(
                      label: s.saveLabel(name),
                      button: true,
                      selected: saved,
                      excludeSemantics: true,
                      child: Material(
                        color: saved ? TamraColors.gold : const Color(0xC70D1219),
                        shape: StadiumBorder(side: BorderSide(color: saved ? TamraColors.gold : const Color(0x40FFFFFF))),
                        child: InkWell(
                          customBorder: const StadiumBorder(),
                          onTap: () => c.toggleSaved(item),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            child: Text(
                              saved ? s.saved : s.save,
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: saved ? TamraColors.onGold : TamraColors.ink),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (course != null)
                    Text('${course.emoji} ${course.text(c.lang).deity}', style: const TextStyle(color: TamraColors.orange, fontSize: 12, fontWeight: FontWeight.w700)),
                  Text(name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  if (item.guide.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Wrap(spacing: 5, runSpacing: 5, children: [
                      for (final g in item.guide)
                        if (s.guides[g] != null) _GuideBadge(label: s.guides[g]!.$1, tip: s.guides[g]!.$2),
                    ]),
                  ],
                  const SizedBox(height: 6),
                  Text(item.summary.pick(key), style: const TextStyle(color: Color(0xFFC3CBD6), fontSize: 13.5)),
                  if (related.isNotEmpty || course != null)
                    Theme(
                      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        childrenPadding: const EdgeInsets.only(bottom: 6),
                        expandedCrossAxisAlignment: CrossAxisAlignment.start,
                        title: Text(
                          '${s.more} (${related.length + (course != null ? 1 : 0)})',
                          style: const TextStyle(color: TamraColors.gold, fontWeight: FontWeight.w700, fontSize: 13),
                        ),
                        children: [
                          if (related.isNotEmpty) Text(s.pairWith, style: metaStyle),
                          for (final r in related)
                            _LinkText(text: '${r.name.pick(key)} · ${s.cats[r.category] ?? ''}', onTap: () => onGoto(r.id)),
                          if (course != null) _LinkText(text: s.courseOf(course.text(c.lang).deity), onTap: () => onCourse(course.id)),
                        ],
                      ),
                    ),
                  const Divider(height: 16),
                  if (item.image != null)
                    _LinkText(
                      text: '📷 ${item.image!.shows} · ${item.image!.license} · ${item.image!.author}',
                      small: true,
                      onTap: () => openExternal(Uri.parse(item.image!.sourceUrl)),
                    ),
                  if (item.location != null)
                    _LinkText(
                      text: '📍 ${s.map} ↗',
                      small: true,
                      onTap: () => openExternal(planner.searchUrl('${item.location!.lat},${item.location!.lng}')),
                    ),
                  if (item.source.isPublic && item.source.url != null)
                    _LinkText(
                      text: '🗂 ${s.sourcePublic}: ${item.source.name}',
                      small: true,
                      onTap: () => openExternal(Uri.parse(item.source.url!)),
                    )
                  else
                    Text('🗂 ${s.sourceSample}', style: metaStyle),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(color: const Color(0xC70D1219), borderRadius: BorderRadius.circular(99)),
        child: Text(text, style: const TextStyle(color: TamraColors.gold, fontSize: 11.5, fontWeight: FontWeight.w700)),
      );
}

class _GuideBadge extends StatelessWidget {
  const _GuideBadge({required this.label, required this.tip});
  final String label;
  final String tip;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tip,
        triggerMode: TooltipTriggerMode.tap, // 휴대폰에는 마우스를 올릴 수 없어 눌러서 설명을 봅니다.
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: TamraColors.light.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: TamraColors.light.withValues(alpha: 0.3)),
          ),
          child: Text(label, style: const TextStyle(color: TamraColors.light, fontSize: 11, fontWeight: FontWeight.w700)),
        ),
      );
}

class _LinkText extends StatelessWidget {
  const _LinkText({required this.text, required this.onTap, this.small = false});
  final String text;
  final VoidCallback onTap;
  final bool small;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(
            text,
            style: TextStyle(
              fontSize: small ? 11.5 : 13,
              color: small ? TamraColors.muted : const Color(0xFFD7DDE6),
              decoration: TextDecoration.underline,
              decorationColor: small ? TamraColors.muted : const Color(0xFFD7DDE6),
            ),
          ),
        ),
      );
}
