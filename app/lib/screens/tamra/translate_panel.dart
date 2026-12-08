import 'package:flutter/material.dart';

import '../../controllers/ai_quota_controller.dart';
import '../../controllers/tamra_translate_controller.dart';
import '../../models/dialect.dart';
import '../../tamra/tamra_planner.dart' as planner;
import '../../tamra/tamra_strings.dart';
import '../../theme.dart';
import 'ai_bar.dart';
import 'tamra_widgets.dart';

/// 제주 말 번역기(웹 "제주 말 번역기"와 같은 모양): 글을 적으면 표준어 · 제주어 · 영어 · 중국어 네 칸으로 옮깁니다.
/// 로그인 · 무료 횟수 규칙은 AI 신탁 · 메뉴판 읽기와 같고, 결과는 늘 "AI 추정"이라고 밝힙니다. 글은 저장하지 않습니다.
class TranslatePanel extends StatefulWidget {
  const TranslatePanel({super.key, required this.s, required this.translate, required this.quota, required this.words, required this.onWord});
  final TamraStrings s;
  final TamraTranslateController translate;
  final AiQuotaController quota;

  /// 사전 낱말(결과의 matched id 를 낱말로 바꾸는 데 씀).
  final List<DialectEntry> words;

  /// 결과의 사전 낱말 칩을 눌렀을 때(사전에서 그 낱말을 찾아 줌).
  final void Function(String word) onWord;

  @override
  State<TranslatePanel> createState() => _TranslatePanelState();
}

class _TranslatePanelState extends State<TranslatePanel> {
  final _text = TextEditingController();
  DialectTranslation? _filled; // 들은 글을 이미 입력칸에 채운 결과(같은 결과를 두 번 채우지 않음)

  @override
  void initState() {
    super.initState();
    widget.translate.addListener(_fillHeard);
  }

  /// 말하기 결과가 오면 AI 가 들은 글을 입력칸에 적습니다. 틀렸으면 고쳐서 '번역하기'로 다시 번역합니다.
  void _fillHeard() {
    final c = widget.translate;
    final r = c.result;
    if (c.heard && c.status == TranslateStatus.done && r != null && !identical(r, _filled)) {
      _filled = r;
      _text.text = r.heard;
    }
  }

  @override
  void dispose() {
    widget.translate.removeListener(_fillHeard);
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final t = s.translateText;
    final c = widget.translate;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final busy = c.status == TranslateStatus.loading;
        final rec = c.stage == VoiceStage.recording;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t['title']!, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(t['hint']!, style: const TextStyle(color: TamraColors.muted, height: 1.5, fontSize: 13.5)),
                const SizedBox(height: 10),
                TextField(
                  controller: _text,
                  maxLength: planner.translateMaxChars,
                  minLines: 2,
                  maxLines: 4,
                  keyboardType: TextInputType.text, // 여러 줄이어도 키보드 줄바꿈 키를 '완료'로
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(hintText: t['place']),
                ),
                Row(children: [
                  FilledButton(onPressed: busy || rec ? null : () => c.translate(_text.text), child: Text(t['btn']!)),
                  if (c.voiceSupported) ...[
                    const SizedBox(width: 8),
                    OutlinedButton(
                      key: const Key('voiceButton'),
                      onPressed: busy && !rec ? null : c.toggleVoice,
                      child: Text(rec ? '${t['micStop']} (${c.secs}${t['sec']})' : t['mic']!),
                    ),
                  ],
                ]),
                if (c.voiceSupported) Padding(padding: const EdgeInsets.only(top: 6), child: Text(t['voiceNote']!, style: const TextStyle(color: TamraColors.muted, fontSize: 12.5, height: 1.5))),
                AiBar(quota: widget.quota, s: s),
                const SizedBox(height: 10),
                _result(context, c, s, t),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _result(BuildContext context, TamraTranslateController c, TamraStrings s, Map<String, String> t) {
    switch (c.status) {
      case TranslateStatus.idle:
        return const SizedBox.shrink();
      case TranslateStatus.loading:
        return Semantics(
            liveRegion: true,
            child: TamraLoadingBox(indicatorKey: const Key('translateSpinner'), message: c.stage == VoiceStage.processing ? t['listening']! : t['loading']!));
      case TranslateStatus.error:
        if (c.block != null) return AiBlockNotice(block: c.block!, wait: c.wait, s: s, onRetry: c.retry);
        if (c.micDenied || c.listenFailure != null) {
          // 말하기 오류는 다시 말하면 되므로 "다시 시도" 단추 없이 안내만 합니다.
          final vkey = c.micDenied
              ? 'micDenied'
              : switch (c.listenFailure!) {
                  planner.ListenError.noVoice => 'noVoice',
                  planner.ListenError.tooLong => 'voiceLong',
                  planner.ListenError.notReady => 'notReady',
                  planner.ListenError.aiDown => 'down',
                  planner.ListenError.offline => 'offline',
                };
          return TamraStateBox(error: true, message: t[vkey]!);
        }
        final key = switch (c.failure) {
          planner.TranslateError.bad => 'bad',
          planner.TranslateError.notReady => 'notReady',
          planner.TranslateError.aiDown => 'down',
          _ => 'offline',
        };
        return TamraStateBox(
          error: true,
          message: t[key]!,
          action: c.failure == planner.TranslateError.bad ? null : OutlinedButton(onPressed: c.retry, child: Text(s.retryLoad)),
        );
      case TranslateStatus.done:
        final r = c.result!;
        final found = [
          for (final id in r.matched)
            for (final w in widget.words)
              if (w.id == id) w,
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (c.heard) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text('🎤 ${t['heard']}', style: const TextStyle(color: TamraColors.gold, fontSize: 12.5, height: 1.5))),
            if (r.mode == 'mock') Padding(padding: const EdgeInsets.only(bottom: 8), child: Text('🧪 ${t['mock']}', style: const TextStyle(color: TamraColors.gold, fontSize: 12.5))),
            _Row(label: t['std']!, text: r.standard),
            if (r.jeju.isNotEmpty) _Row(label: t['jeju']!, text: r.jeju),
            _Row(label: t['en']!, text: r.en),
            _Row(label: t['zh']!, text: r.zh),
            if (found.isNotEmpty) ...[
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('${t['matched']}:', style: const TextStyle(color: TamraColors.muted, fontSize: 12.5)),
                  for (final w in found) ActionChip(label: Text(w.word), onPressed: () => widget.onWord(w.word)),
                ],
              ),
            ],
            const SizedBox(height: 6),
            Text('⚠️ ${t['estimate']}', style: const TextStyle(color: TamraColors.muted, fontSize: 12.5, height: 1.5)),
          ],
        );
    }
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.text});
  final String label;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: TamraColors.muted, fontSize: 12)),
            const SizedBox(height: 2),
            SelectableText(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, height: 1.4)),
          ],
        ),
      );
}
