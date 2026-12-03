import 'package:flutter/material.dart';

import '../../controllers/tamra_controller.dart';
import '../../controllers/tamra_oracle_controller.dart';
import '../../models/tamra.dart';
import '../../tamra/tamra_content.dart';
import '../../tamra/tamra_planner.dart' as planner;
import '../../tamra/tamra_strings.dart';
import '../../theme.dart';
import 'ai_bar.dart';
import 'tamra_widgets.dart';

/// AI 신탁 플래너의 결과 칸: 신탁 글 → 하루씩 시간표(Core × Light) → 논알코올 대안 → 음주운전 금지 안내.
/// 신탁 탭(퀴즈로 짜기)과 내 탐라 리스트(담은 것으로 짜기)가 함께 씁니다. 웹 index.html 의 planHtml 과 같은 순서.
class OraclePlanView extends StatelessWidget {
  const OraclePlanView({super.key, required this.plan, required this.c, required this.onGoCourse, this.onAgain});

  final TamraOracleController plan;
  final TamraController c;

  /// "수호신 코스 · 패스포트 보기"를 누르면 그 코스 id 로 부릅니다.
  final ValueChanged<String> onGoCourse;

  /// "다시 고르기"(퀴즈에서만). null 이면 단추를 그리지 않습니다.
  final VoidCallback? onAgain;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([plan, c]),
      builder: (context, _) {
        final s = TamraStrings.of(c.lang);
        switch (plan.status) {
          case OracleStatus.idle:
            return const SizedBox.shrink();
          case OracleStatus.loading:
            return Semantics(liveRegion: true, child: TamraStateBox(message: s.planLoading));
          case OracleStatus.error:
            // AI 이용 규칙(로그인 · 횟수 · 분당 제한)에 막혔으면 까닭과 다음 행동을 고른 언어로.
            if (plan.block != null) {
              return AiBlockNotice(block: plan.block!, wait: plan.wait, s: s, onRetry: plan.retry);
            }
            return TamraStateBox(
              error: true,
              // 서버가 꺼졌으면 고른 언어의 안내만, 서버가 까닭을 알려 줬으면(예: 담은 것이 신화뿐) 그 까닭을.
              message: plan.offline ? s.loadError : plan.error,
              action: OutlinedButton(onPressed: plan.retry, child: Text(s.planRetry)),
            );
          case OracleStatus.done:
            return _Plan(d: plan.data!, c: c, s: s, onGoCourse: onGoCourse, onAgain: onAgain);
        }
      },
    );
  }
}

class _Plan extends StatelessWidget {
  const _Plan({required this.d, required this.c, required this.s, required this.onGoCourse, this.onAgain});
  final TamraOracle d;
  final TamraController c;
  final TamraStrings s;
  final ValueChanged<String> onGoCourse;
  final VoidCallback? onAgain;

  @override
  Widget build(BuildContext context) {
    final course = courseById(d.course) ?? tamraCourses.first;
    final index = d.itemIndex;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: TamraColors.surface2,
        borderRadius: BorderRadius.circular(TamraRadius.card),
        border: Border.all(color: TamraColors.gold),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(child: Text(course.emoji, style: const TextStyle(fontSize: 40))),
          const SizedBox(height: 8),
          Eyebrow('${s.oracleVoice} · ${course.text(c.lang).deity}'),
          const SizedBox(height: 6),
          Text('“${d.oracle}”', style: const TextStyle(fontSize: 17, fontStyle: FontStyle.italic, height: 1.6)),
          if (d.byRule) ...[const SizedBox(height: 10), _RuleBadge(text: s.ruleBadge)],
          if (d.skipped.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(s.skippedNote(d.skipped.length), style: const TextStyle(color: TamraColors.muted, fontSize: 12.5)),
          ],
          for (final day in d.days) ...[
            const SizedBox(height: 20),
            Text(s.dayLabel(day.day),
                style: const TextStyle(color: TamraColors.muted, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 1.5)),
            const SizedBox(height: 10),
            if (day.tasting) _TastingMove(s: s, maps: planner.dayMaps(day, index)),
            for (final slot in day.slots) _slot(slot, index[slot.itemId]),
          ],
          if (d.sober.isNotEmpty) ...[const SizedBox(height: 8), _Sober(d: d, index: index, lang: c.lang, s: s)],
          const SizedBox(height: 14),
          NoDriveNote(text: s.noDrive),
          const SizedBox(height: 16),
          Wrap(spacing: 10, runSpacing: 10, children: [
            GradButton(label: '${s.seeOracleCourse} →', onPressed: () => onGoCourse(course.id)),
            if (onAgain != null) OutlinedButton(onPressed: onAgain, child: Text(s.planAgain)),
          ]),
        ],
      ),
    );
  }

  Widget _slot(TamraOracleSlot slot, TamraItem? item) {
    final saved = c.isSaved(slot.itemId);
    return ItinSlot(
      core: slot.core,
      kind: slot.core ? s.coreKind : s.lightKind,
      time: slot.time,
      title: slot.title,
      body: slot.reason,
      action: item == null
          ? null
          : Semantics(
              button: true,
              selected: saved,
              label: s.saveLabel(slot.title),
              excludeSemantics: true,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                  minimumSize: Size.zero,
                  foregroundColor: saved ? TamraColors.light : TamraColors.ink,
                  side: BorderSide(color: saved ? TamraColors.light : TamraColors.line),
                  textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                onPressed: () => c.toggleSaved(item),
                child: Text(saved ? s.saved : s.save),
              ),
            ),
    );
  }
}

/// 시음이 있는 날: 차를 두고 대중교통 · 택시로. 그날 칸들을 잇는 구글 지도 대중교통 길찾기를 붙입니다.
class _TastingMove extends StatelessWidget {
  const _TastingMove({required this.s, required this.maps});
  final TamraStrings s;
  final planner.MapsLink maps;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TamraBox(
          color: TamraColors.light.withValues(alpha: 0.08),
          borderColor: TamraColors.light.withValues(alpha: 0.45),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('🍶 ${s.tastingDay}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              if (maps.url != null)
                TextButton(
                  style: TextButton.styleFrom(padding: EdgeInsets.zero, foregroundColor: TamraColors.light),
                  onPressed: () => openExternal(maps.url!),
                  child: Text('${s.transitMaps} ↗'),
                ),
            ],
          ),
        ),
      );
}

/// 운전자를 위한 논알코올 대안. 일정에 들어간 전통주마다 한 줄(서버가 정함).
class _Sober extends StatelessWidget {
  const _Sober({required this.d, required this.index, required this.lang, required this.s});
  final TamraOracle d;
  final Map<String, TamraItem> index;
  final TamraLang lang;
  final TamraStrings s;

  @override
  Widget build(BuildContext context) => TamraBox(
        color: TamraColors.surface,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.soberTitle, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            for (final x in d.sober)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text.rich(TextSpan(children: [
                  TextSpan(
                    text: index[x.itemId]?.name.pick(lang.serverKey) ?? x.itemId,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(text: ' → ${x.text}', style: const TextStyle(color: TamraColors.muted)),
                ])),
              ),
          ],
        ),
      );
}

class _RuleBadge extends StatelessWidget {
  const _RuleBadge({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: TamraColors.muted.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: TamraColors.line),
        ),
        child: Text(text, style: const TextStyle(color: TamraColors.muted, fontSize: 12)),
      );
}
