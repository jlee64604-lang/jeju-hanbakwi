import 'package:flutter/material.dart';

import '../../controllers/ai_quota_controller.dart';
import '../../controllers/tamra_controller.dart';
import '../../controllers/tamra_menu_scan_controller.dart';
import '../../models/tamra.dart';
import '../../tamra/photo_picker.dart';
import '../../tamra/tamra_content.dart';
import '../../tamra/tamra_planner.dart' as planner;
import '../../tamra/tamra_strings.dart';
import '../../theme.dart';
import 'ai_bar.dart';
import 'tamra_dialogs.dart';
import 'tamra_widgets.dart';

/// 메뉴 디코더 맨 위의 "메뉴판 찍기": 사진을 골라 AI 로 읽고, 줄마다 성공 · 확인 필요 · 실패로 보여 줍니다.
/// 사진은 서버에 저장하지 않습니다. 로그인 · 무료 횟수 규칙은 AI 신탁과 같습니다.
class MenuScanPanel extends StatelessWidget {
  const MenuScanPanel({super.key, required this.c, required this.scan, required this.quota, required this.pick});
  final TamraController c;
  final TamraMenuScanController scan;
  final AiQuotaController quota;
  final PhotoPicker pick;

  Future<void> _choose(PhotoSource source) async {
    final bytes = await pick(source);
    if (bytes != null) await scan.scanBytes(bytes);
  }

  @override
  Widget build(BuildContext context) {
    final s = TamraStrings.of(c.lang);
    final t = s.scanText;
    return ListenableBuilder(
      listenable: Listenable.merge([scan, c]),
      builder: (context, _) {
        final busy = scan.status == ScanStatus.loading;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t['hint']!, style: const TextStyle(color: Color(0xFFC3CBD6), height: 1.6)),
                const SizedBox(height: 12),
                Wrap(spacing: 10, runSpacing: 8, children: [
                  FilledButton(onPressed: busy ? null : () => _choose(PhotoSource.camera), child: Text(t['camera']!)),
                  OutlinedButton(onPressed: busy ? null : () => _choose(PhotoSource.gallery), child: Text(t['gallery']!)),
                  if (scan.status != ScanStatus.idle && !busy) TextButton(onPressed: scan.clear, child: Text(t['again']!)),
                ]),
                AiBar(quota: quota, s: s),
                const SizedBox(height: 12),
                _result(context, s, t),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _result(BuildContext context, TamraStrings s, Map<String, String> t) {
    switch (scan.status) {
      case ScanStatus.idle:
        return const SizedBox.shrink();
      case ScanStatus.loading:
        // 읽는 데 몇 초 걸려서, 글자 옆에 돌아가는 표시를 붙여 멈춘 것이 아님을 보여 줍니다.
        return TamraBox(
          child: Row(children: [
            const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, key: Key('menuScanSpinner'))),
            const SizedBox(width: 12),
            Expanded(child: Text('⏳ ${t['loading']!}', style: const TextStyle(color: TamraColors.muted))),
          ]),
        );
      case ScanStatus.error:
        if (scan.block != null) return AiBlockNotice(block: scan.block!, wait: scan.wait, s: s, onRetry: scan.retry);
        final key = switch (scan.failure) {
          planner.ScanError.retake => 'retake',
          planner.ScanError.tooLarge => 'tooLarge',
          planner.ScanError.notReady => 'notReady',
          planner.ScanError.aiDown => 'aiDown',
          planner.ScanError.badPhoto => 'badPhoto',
          _ => 'offline',
        };
        final canRetry = scan.failure != planner.ScanError.tooLarge && scan.failure != planner.ScanError.badPhoto;
        return TamraStateBox(
          error: true,
          message: t[key]!,
          action: canRetry ? OutlinedButton(onPressed: scan.retry, child: Text(s.planRetry)) : null,
        );
      case ScanStatus.done:
        final n = scan.counts;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (scan.mode == 'mock') Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(t['mock']!, style: const TextStyle(color: TamraColors.gold, fontSize: 12.5))),
          if (scan.kind == 'food') Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(t['food']!, style: const TextStyle(color: TamraColors.muted, fontSize: 13))),
          Text(s.scanSummary(n.matched, n.confirm, n.unknown), style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          for (var i = 0; i < scan.items.length; i++)
            Padding(padding: const EdgeInsets.only(bottom: 10), child: _Line(index: i, line: scan.items[i], scan: scan, c: c, s: s, t: t)),
        ]);
    }
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.index, required this.line, required this.scan, required this.c, required this.s, required this.t});
  final int index;
  final TamraMenuLine line;
  final TamraMenuScanController scan;
  final TamraController c;
  final TamraStrings s;
  final Map<String, String> t;

  @override
  Widget build(BuildContext context) {
    final key = c.lang.serverKey;
    final price = line.price ?? t['noPrice']!;
    final original = Text('${t['onMenu']}: ${line.original} · $price', style: const TextStyle(color: TamraColors.muted, fontSize: 12.5));
    final menu = line.menu;
    return TamraBox(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        original,
        const SizedBox(height: 6),
        if (line.status == 'matched' && menu != null) ...[
          Text(menu.name.pick(key), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(menu.summary.pick(key), style: const TextStyle(color: Color(0xFFC3CBD6), height: 1.55)),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => showPaperCard(
              context,
              s: s,
              lang: c.lang,
              forText: s.orderFor,
              order: OrderSpec(korean: menu.name.ko, unit: orderUnits['food']!),
              meaning: c.lang == TamraLang.ko ? '' : '${s.orderMeaning(menu.name.ko)} (${menu.name.pick(key)})',
            ),
            child: Text(t['order']!),
          ),
        ] else if (line.status == 'confirm') ...[
          for (final cand in line.candidates)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: OutlinedButton(onPressed: () => scan.choose(index, cand.id), child: Text(s.scanMaybe(cand.name.pick(key)))),
            ),
          TextButton(onPressed: () => scan.reject(index), child: Text(t['notThis']!)),
        ] else
          Text('❌ ${t['unknown']}', style: const TextStyle(color: TamraColors.wrong, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}
