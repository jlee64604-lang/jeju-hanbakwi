import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../controllers/tamra_controller.dart';
import '../../controllers/tamra_oracle_controller.dart';
import '../../models/tamra.dart';
import '../../tamra/tamra_content.dart';
import '../../tamra/tamra_planner.dart' as planner;
import '../../tamra/tamra_strings.dart';
import '../../theme.dart';
import 'ai_bar.dart';
import 'tamra_dialogs.dart';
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
            return Semantics(
              liveRegion: true,
              child: TamraLoadingBox(indicatorKey: const Key('oraclePlanSpinner'), message: s.planLoading),
            );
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
            // 새 결과가 오면 Day 탭을 처음으로 되돌리려고 결과마다 다른 key 를 줍니다.
            return _Plan(key: ObjectKey(plan.data), d: plan.data!, c: c, s: s, onGoCourse: onGoCourse, onAgain: onAgain);
        }
      },
    );
  }
}

class _Plan extends StatefulWidget {
  const _Plan({super.key, required this.d, required this.c, required this.s, required this.onGoCourse, this.onAgain});
  final TamraOracle d;
  final TamraController c;
  final TamraStrings s;
  final ValueChanged<String> onGoCourse;
  final VoidCallback? onAgain;

  @override
  State<_Plan> createState() => _PlanState();
}

class _PlanState extends State<_Plan> {
  int _tab = 0; // 여러 날이면 Day 탭으로 하루씩

  TamraOracle get d => widget.d;
  TamraController get c => widget.c;
  TamraStrings get s => widget.s;

  @override
  Widget build(BuildContext context) {
    final onGoCourse = widget.onGoCourse, onAgain = widget.onAgain;
    final many = d.days.length > 1;
    final shown = many ? [d.days[_tab.clamp(0, d.days.length - 1)]] : d.days;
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
          if (d.mock) ...[const SizedBox(height: 10), _RuleBadge(text: s.mockBadge)],
          ..._stepFour(),
          if (d.skipped.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(s.skippedNote(d.skipped.length), style: const TextStyle(color: TamraColors.muted, fontSize: 12.5)),
          ],
          if (many) ...[
            const SizedBox(height: 18),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (var i = 0; i < d.days.length; i++)
                ChoiceChip(
                  label: Text(s.dayTab(d.days[i].day)),
                  selected: i == _tab,
                  onSelected: (_) => setState(() => _tab = i),
                ),
            ]),
          ],
          for (final day in shown) ...[
            const SizedBox(height: 20),
            Text(s.dayLabel(day.day),
                style: const TextStyle(color: TamraColors.muted, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 1.5)),
            const SizedBox(height: 10),
            if (day.tasting) _TastingMove(s: s, maps: planner.dayMaps(day, index)),
            for (final slot in day.slots) _slot(slot, index[slot.itemId]),
          ],
          const SizedBox(height: 8),
          _PlaceBox(c: c, s: s, course: course),
          if (d.sober.isNotEmpty) ...[const SizedBox(height: 8), _Sober(d: d, index: index, lang: c.lang, s: s)],
          const SizedBox(height: 14),
          NoDriveNote(text: s.noDrive),
          const SizedBox(height: 16),
          Wrap(spacing: 10, runSpacing: 10, children: [
            GradButton(label: '${s.seeOracleCourse} →', onPressed: () => onGoCourse(course.id)),
            if (onAgain != null) OutlinedButton(onPressed: onAgain, child: Text(s.planAgain)),
          ]),
          // 개발용(디버그 빌드 + 서버가 ORACLE_CHAT_DEBUG 일 때만): 조건 JSON 과 원본 응답을 접어서.
          if (kDebugMode && d.debug != null) _DevDebug(title: s.devTitle, debug: d.debug!),
        ],
      ),
    );
  }

  /// STEP 4 문장이 있을 때만: 신탁의 말 · 못 찾음 안내 · "이렇게 반영했어요" · 바꾼 곳 · "이렇게 가정했어요".
  List<Widget> _stepFour() {
    if (d.type == null) return const [];
    const small = TextStyle(color: TamraColors.muted, fontSize: 12);
    return [
      if ((d.type == 'plan' || d.type == 'not_found') && d.message.isNotEmpty) ...[
        const SizedBox(height: 12),
        Text(d.message, style: const TextStyle(height: 1.6)),
      ],
      if (d.applied.isNotEmpty) ...[
        const SizedBox(height: 12),
        Text('✔ ${s.appliedLabel}: ${d.applied.join(' · ')}',
            style: const TextStyle(color: TamraColors.gold, fontWeight: FontWeight.w700, fontSize: 14)),
      ],
      for (final o in d.overrides) ...[const SizedBox(height: 4), Text('↻ $o', style: small)],
      if (d.assumptions.isNotEmpty) ...[
        const SizedBox(height: 4),
        Text('${s.assumeLabel}: ${d.assumptions.join(' · ')}', style: small),
      ],
    ];
  }

  Widget _slot(TamraOracleSlot slot, TamraItem? item) {
    final saved = c.isSaved(slot.itemId);
    return ItinSlot(
      core: slot.core,
      kind: slot.core ? s.coreKind : s.lightKind,
      time: slot.time,
      title: slot.title,
      body: [
        slot.reason,
        if (slot.pairing != null && d.itemIndex[slot.pairing] != null)
          '🍶 ${s.oraclePairing}: ${d.itemIndex[slot.pairing]!.name.pick(c.lang.serverKey)}',
        if (slot.buyOnly) '🛍️ ${s.buyOnly}',
      ].join('\n'),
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

/// 결과에서 바로 보는 이 코스의 장소: 술 빚는 곳 · 음식 · 하이라이트 장소 + 지도 · 길 안내.
/// 코스 탭에 있던 내용을 결과 화면에도 보여 줍니다(코스 탭으로 가지 않아도 확인).
class _PlaceBox extends StatelessWidget {
  const _PlaceBox({required this.c, required this.s, required this.course});
  final TamraController c;
  final TamraStrings s;
  final TamraCourse course;

  @override
  Widget build(BuildContext context) {
    final x = course.text(c.lang);
    Widget row(String emoji, String label, String text, {String? sub}) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(child: Text(emoji, style: const TextStyle(fontSize: 18))),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: const TextStyle(color: TamraColors.muted, fontSize: 12)),
                    Text(text, style: const TextStyle(fontWeight: FontWeight.w700)),
                    if (sub != null) Text(sub, style: const TextStyle(color: TamraColors.muted, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
        );
    return TamraBox(
      key: const Key('oraclePlaceBox'),
      color: TamraColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('📍 ${s.placesTitle}', style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          row('🍶', s.itin1, x.spirit, sub: x.region),
          row('🍽️', s.itin2, x.food),
          row('🌸', s.itin3, x.place, sub: x.activity),
          Wrap(spacing: 8, runSpacing: 4, children: [
            OutlinedButton(onPressed: () => openExternal(planner.searchUrl(course.mapQuery)), child: Text('🗺 ${s.mapBtn}')),
            OutlinedButton(
              onPressed: () {
                c.selectCourse(course.id); // 길 안내 카드는 선택된 코스 기준이라 이 결과의 코스로 맞춥니다.
                showLastMile(context, c);
              },
              child: Text('📍 ${s.lmBtn}'),
            ),
          ]),
        ],
      ),
    );
  }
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

class _DevDebug extends StatelessWidget {
  const _DevDebug({required this.title, required this.debug});
  final String title;
  final Map<String, dynamic> debug;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(color: TamraColors.muted, fontSize: 11, fontFamily: 'monospace');
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text(title, style: const TextStyle(color: TamraColors.muted, fontSize: 12)),
      children: [
        SelectableText(const JsonEncoder.withIndent('  ').convert(debug['stage1_conditions']), style: style),
        const SizedBox(height: 8),
        SelectableText('${debug['stage1_raw'] ?? ''}', style: style),
        const SizedBox(height: 8),
        SelectableText('${debug['stage2_raw'] ?? ''}', style: style),
      ],
    );
  }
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
