import 'package:flutter/material.dart';

import '../../controllers/ai_quota_controller.dart';
import '../../controllers/tamra_dialect_controller.dart';
import '../../controllers/tamra_translate_controller.dart';
import '../../controllers/tamra_travel_controller.dart';
import '../../models/dialect.dart';
import '../../tamra/tamra_content.dart';
import '../../tamra/tamra_strings.dart';
import '../../theme.dart';
import 'tamra_widgets.dart';
import 'translate_panel.dart';
import 'travel_sheet.dart';

/// 제주어 사전 탭: 검색 + 분류 칩 + 카드(제주어 · 뜻 · 설명 · 출처 링크). 웹 "제주어 사전"과 같은 자료입니다.
class DialectTab extends StatefulWidget {
  const DialectTab({super.key, required this.s, required this.lang, required this.dialect, required this.travel, required this.translate, required this.quota});
  final TamraStrings s;
  final TamraLang lang;
  final TamraDialectController dialect;
  final TamraTravelController travel;
  final TamraTranslateController translate;
  final AiQuotaController quota;

  @override
  State<DialectTab> createState() => _DialectTabState();
}

class _DialectTabState extends State<DialectTab> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// 번역 결과의 사전 낱말 칩: 전체 분류에서 그 낱말을 찾아 줍니다.
  void _findWord(String word) {
    widget.dialect.setGroup('');
    widget.dialect.setQuery(word);
    _search.text = word;
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final lang = widget.lang;
    final dialect = widget.dialect;
    final travel = widget.travel;
    final t = s.dialectText;
    return ListenableBuilder(
      listenable: dialect,
      builder: (context, _) {
        final shown = dialect.shown;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(t['title']!, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(t['lead']!, style: const TextStyle(color: TamraColors.muted, height: 1.5)),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton(onPressed: () => showTravelSheet(context, travel: travel, s: s, lang: lang), child: Text(t['travelBtn']!)),
            ),
            const SizedBox(height: 12),
            TranslatePanel(s: s, translate: widget.translate, quota: widget.quota, words: dialect.items, onWord: _findWord),
            const SizedBox(height: 12),
            TextField(
              controller: _search,
              onChanged: dialect.setQuery,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: t['search']),
            ),
            if (dialect.status == DialectStatus.done) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final g in ['', ...dialect.groups])
                    ChoiceChip(label: Text(g.isEmpty ? t['all']! : g), selected: dialect.group == g, onSelected: (_) => dialect.setGroup(g)),
                ],
              ),
            ],
            const SizedBox(height: 12),
            if (dialect.status == DialectStatus.loading) Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(s.loading)))
            else if (dialect.status == DialectStatus.error) _ErrorBox(s: s, message: dialect.error, onRetry: dialect.load)
            else if (shown.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(t['empty']!)))
            else ...[
              for (final e in shown) DialectCard(e: e, s: s, lang: lang),
              const SizedBox(height: 8),
              Text('ⓘ ${t['license']}', style: const TextStyle(color: TamraColors.muted, fontSize: 12.5, height: 1.5)),
            ],
          ],
        );
      },
    );
  }
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({required this.s, required this.message, required this.onRetry});
  final TamraStrings s;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(s.loadError, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: onRetry, child: Text(s.retryLoad)),
        ],
      );
}

/// 사전 낱말 한 장. 출처 링크는 항상 보입니다(공공누리 "출처표시").
class DialectCard extends StatelessWidget {
  const DialectCard({super.key, required this.e, required this.s, required this.lang});
  final DialectEntry e;
  final TamraStrings s;
  final TamraLang lang;

  @override
  Widget build(BuildContext context) {
    final t = s.dialectText;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(e.category, style: const TextStyle(color: TamraColors.gold, fontSize: 12.5, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(e.word, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text('${t['std']} · ${e.standard}', style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(e.explain, style: const TextStyle(height: 1.5)),
            if (lang != TamraLang.ko && e.en.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(e.en, style: const TextStyle(color: TamraColors.muted, fontStyle: FontStyle.italic, height: 1.4)),
            ],
            if (e.also.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('${t['also']}: ${e.also.join(' · ')}', style: const TextStyle(color: TamraColors.muted, fontSize: 12.5)),
            ],
            const SizedBox(height: 8),
            Text(t['src']!, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
            for (final src in e.sources)
              InkWell(
                onTap: () => openExternal(Uri.parse(src.url)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Text('${src.name} ↗', style: const TextStyle(color: TamraColors.light, decoration: TextDecoration.underline, fontSize: 13)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
