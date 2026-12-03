import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../controllers/menu_scan_controller.dart';
import '../../controllers/tamra_controller.dart';
import '../../tamra/tamra_content.dart';
import '../../tamra/tamra_planner.dart' show MenuScanError, photoMaxSide;
import '../../tamra/tamra_strings.dart';
import '../../theme.dart';
import 'tamra_dialogs.dart';
import 'tamra_widgets.dart';

/// 카메라 · 사진첩에서 사진 한 장을 가져옵니다. 취소하면 null. (테스트에서는 가짜로 바꿉니다)
typedef PhotoPicker = Future<Uint8List?> Function(ImageSource source);

/// 기본 사진 가져오기: image_picker 가 긴 변 1500px 이하 · JPEG 품질 85 로 줄여서 줍니다(Vercel 요청 크기 대비).
Future<Uint8List?> pickMenuPhoto(ImageSource source) async {
  final file = await ImagePicker().pickImage(
    source: source,
    maxWidth: photoMaxSide.toDouble(),
    maxHeight: photoMaxSide.toDouble(),
    imageQuality: 85,
  );
  return file?.readAsBytes();
}

/// 메뉴 디코더: 기계 번역 오역(몸국 → Body Soup)을 바로잡고, 유래 · 페어링과 주문 카드를 보여 줍니다.
/// 카드 아래 📷 메뉴판 찍기: 메뉴판 사진을 서버로 보내 메뉴 이름 · 가격을 읽습니다(웹 메뉴 디코더와 같은 기능).
class DecoderTab extends StatelessWidget {
  const DecoderTab({super.key, required this.c, required this.scan, this.pickPhoto = pickMenuPhoto});
  final TamraController c;
  final MenuScanController scan;
  final PhotoPicker pickPhoto;

  @override
  Widget build(BuildContext context) {
    final s = TamraStrings.of(c.lang);
    return TamraPage(
      children: [
        TamraHeader(eyebrow: 'Anti-Mistranslation & Mariage Guide', title: s.decTitle, lead: s.decLead),
        for (final d in tamraDishes)
          Padding(padding: const EdgeInsets.only(bottom: 16), child: _DishCard(dish: d, c: c, s: s)),
        _MenuScanCard(scan: scan, s: s, pickPhoto: pickPhoto),
      ],
    );
  }
}

/// 📷 메뉴판 찍기 카드(디자인은 최소한). 처리 중에는 "신탁을 해독하는 중…" + 버튼 잠김.
class _MenuScanCard extends StatelessWidget {
  const _MenuScanCard({required this.scan, required this.s, required this.pickPhoto});
  final MenuScanController scan;
  final TamraStrings s;
  final PhotoPicker pickPhoto;

  Future<void> _take(ImageSource source) async {
    final Uint8List? bytes;
    try {
      bytes = await pickPhoto(source);
    } catch (_) {
      // 카메라가 없거나(에뮬레이터 · 권한 거절) 사진을 읽지 못함 — 화면은 그대로, 까닭만 알려 줍니다.
      scan.fail(source == ImageSource.camera ? MenuScanError.noCamera : MenuScanError.badPhoto);
      return;
    }
    if (bytes != null) await scan.decode(bytes); // null = 사용자가 취소
  }

  String _errorText(MenuScanError why) => switch (why) {
        MenuScanError.retake => s.scanRetake,
        MenuScanError.tooLarge => s.scanTooLarge,
        MenuScanError.notReady => s.scanNotReady,
        MenuScanError.aiDown => s.scanAiDown,
        MenuScanError.offline => s.scanOffline,
        MenuScanError.badPhoto => s.scanBadPhoto,
        MenuScanError.noCamera => s.scanNoCamera,
      };

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: scan,
      builder: (context, _) {
        final busy = scan.busy;
        final camera = GradButton(label: s.scanBtn, onPressed: () => _take(ImageSource.camera));
        return Card(
          key: const Key('menuScanCard'),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.scanHint, style: const TextStyle(color: TamraColors.muted, fontSize: 14)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    // 처리 중에는 두 번 누르지 않게 잠급니다.
                    busy ? IgnorePointer(child: Opacity(opacity: 0.6, child: camera)) : camera,
                    TextButton(onPressed: busy ? null : () => _take(ImageSource.gallery), child: Text(s.scanGallery)),
                  ],
                ),
                const SizedBox(height: 12),
                ..._result(),
              ],
            ),
          ),
        );
      },
    );
  }

  List<Widget> _result() {
    switch (scan.status) {
      case MenuScanStatus.idle:
        return const [];
      case MenuScanStatus.loading:
        return [
          Row(children: [
            const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
            const SizedBox(width: 10),
            Text('⏳ ${s.scanLoading}', style: const TextStyle(color: TamraColors.muted)),
          ]),
        ];
      case MenuScanStatus.error:
        return [TamraStateBox(message: _errorText(scan.error ?? MenuScanError.offline), error: true)];
      case MenuScanStatus.done:
        final found = scan.result!;
        return [
          if (found.mock) Text(s.scanMock, style: const TextStyle(color: TamraColors.muted, fontSize: 12.5)),
          Text(s.scanCount(found.items.length), style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          for (final line in found.items)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: TamraColors.line))),
              child: Row(
                children: [
                  Expanded(child: Text(line.original, locale: const Locale('ko'))), // 메뉴판에 적힌 그대로
                  Text(
                    line.price ?? s.scanNoPrice,
                    style: TextStyle(color: line.price == null ? TamraColors.muted : TamraColors.gold, fontFeatures: const [FontFeature.tabularFigures()]),
                  ),
                ],
              ),
            ),
        ];
    }
  }
}

class _DishCard extends StatelessWidget {
  const _DishCard({required this.dish, required this.c, required this.s});
  final TamraDish dish;
  final TamraController c;
  final TamraStrings s;

  @override
  Widget build(BuildContext context) {
    final x = dish.text(c.lang);
    const bodyStyle = TextStyle(color: Color(0xFFC3CBD6), fontSize: 14.5, height: 1.6);
    const goldBold = TextStyle(color: TamraColors.gold, fontWeight: FontWeight.w700);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(color: TamraColors.wrong.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(99)),
                  child: Text('✕ “${dish.wrong}” (${s.wrongTag})', style: const TextStyle(color: TamraColors.wrong, fontSize: 12.5, fontWeight: FontWeight.w700)),
                ),
                Text(dish.romanized, style: const TextStyle(color: TamraColors.muted, fontSize: 12.5, fontFamily: 'monospace')),
              ],
            ),
            const SizedBox(height: 8),
            Text(dish.korean, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
            Text('◯ ${x.proper}', style: const TextStyle(color: TamraColors.right, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Text.rich(TextSpan(children: [TextSpan(text: '📖 ${s.storyLabel}: ', style: goldBold), TextSpan(text: x.story)]), style: bodyStyle),
            const SizedBox(height: 10),
            TamraBox(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Text.rich(TextSpan(children: [TextSpan(text: '🍷 ${s.pairLabel}: ', style: goldBold), TextSpan(text: x.pairing)]), style: bodyStyle),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => showPaperCard(
                  context,
                  s: s,
                  lang: c.lang,
                  forText: s.orderFor,
                  order: OrderSpec(korean: dish.korean, unit: orderUnits['food']!),
                  meaning: c.lang == TamraLang.ko ? '' : '${s.orderMeaning(dish.korean)} (${x.proper})',
                ),
                child: Text('🗨️ ${s.orderBtn}'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
