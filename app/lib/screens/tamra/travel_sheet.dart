import 'package:flutter/material.dart';

import '../../controllers/tamra_travel_controller.dart';
import '../../models/dialect.dart';
import '../../tamra/tamra_content.dart';
import '../../tamra/tamra_strings.dart';
import '../../theme.dart';
import 'tamra_widgets.dart';

/// "여행 제주어" 팝업(아래에서 올라오는 시트). 분류 칩 + 카드(제주어 · 표준어 · 쓰는 때 · 출처 링크).
Future<void> showTravelSheet(BuildContext context, {required TamraTravelController travel, required TamraStrings s, required TamraLang lang}) {
  travel.ensureLoaded();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: TamraColors.surface,
    builder: (_) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      builder: (ctx, scroll) => _TravelSheet(travel: travel, s: s, lang: lang, scroll: scroll),
    ),
  );
}

class _TravelSheet extends StatelessWidget {
  const _TravelSheet({required this.travel, required this.s, required this.lang, required this.scroll});
  final TamraTravelController travel;
  final TamraStrings s;
  final TamraLang lang;
  final ScrollController scroll;

  @override
  Widget build(BuildContext context) {
    final t = s.dialectText;
    return ListenableBuilder(
      listenable: travel,
      builder: (context, _) {
        final shown = travel.shown;
        return ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            Text(t['travelTitle']!, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(t['travelLead']!, style: const TextStyle(color: TamraColors.muted, height: 1.5)),
            if (travel.status == TravelStatus.done) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final c in ['', ...travel.categories])
                    ChoiceChip(label: Text(c.isEmpty ? t['travelAll']! : c), selected: travel.category == c, onSelected: (_) => travel.setCategory(c)),
                ],
              ),
            ],
            const SizedBox(height: 12),
            if (travel.status == TravelStatus.idle || travel.status == TravelStatus.loading)
              Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(s.loading)))
            else if (travel.status == TravelStatus.error)
              Column(children: [
                Text(s.loadError, textAlign: TextAlign.center),
                const SizedBox(height: 8),
                OutlinedButton(onPressed: travel.load, child: Text(s.retryLoad)),
              ])
            else if (shown.isEmpty)
              Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(t['empty']!)))
            else ...[
              for (final p in shown) _PhraseCard(p: p, s: s, lang: lang),
              const SizedBox(height: 8),
              Text('ⓘ ${travel.notice} ${t['license']}', style: const TextStyle(color: TamraColors.muted, fontSize: 12.5, height: 1.5)),
            ],
          ],
        );
      },
    );
  }
}

class _PhraseCard extends StatelessWidget {
  const _PhraseCard({required this.p, required this.s, required this.lang});
  final TravelPhrase p;
  final TamraStrings s;
  final TamraLang lang;

  @override
  Widget build(BuildContext context) {
    final t = s.dialectText;
    final tr = switch (lang) { TamraLang.en => p.en, TamraLang.zhTw => p.zh, _ => '' };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(p.category, style: const TextStyle(color: TamraColors.gold, fontSize: 12.5, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(p.jeju, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(p.standard, style: const TextStyle(fontWeight: FontWeight.w600)),
            if (tr.isNotEmpty) ...[const SizedBox(height: 4), Text(tr, style: const TextStyle(fontSize: 13.5))],
            const SizedBox(height: 6),
            Text('${t['travelWhen']} · ${p.situation}', style: const TextStyle(color: TamraColors.muted, fontSize: 13, height: 1.4)),
            const SizedBox(height: 6),
            for (final src in p.sources)
              InkWell(
                onTap: () => openExternal(Uri.parse(src.url)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Text('${src.name} ↗', style: const TextStyle(color: TamraColors.light, decoration: TextDecoration.underline, fontSize: 12.5)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
