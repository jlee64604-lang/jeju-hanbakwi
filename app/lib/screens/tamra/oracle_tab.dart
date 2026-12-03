import 'package:flutter/material.dart';

import '../../controllers/ai_quota_controller.dart';
import '../../controllers/tamra_controller.dart';
import '../../controllers/tamra_oracle_controller.dart';
import '../../tamra/tamra_content.dart';
import '../../tamra/tamra_planner.dart' as planner;
import '../../tamra/tamra_strings.dart';
import '../../theme.dart';
import 'ai_bar.dart';
import 'oracle_plan_view.dart';
import 'tamra_widgets.dart';

/// AI 신탁 플래너: 풍미 · 풍경 · 페이스 세 가지 + 바라는 조건(자유 입력)을 보내면
/// 서버(POST /tamra/oracle)가 탐라 아카이브 항목 안에서만 신탁 글과 시간표를 짜 줍니다.
/// 서버에 AI 키가 없거나 AI 가 실패하면 서버가 규칙으로 대신 짜고, 화면은 "간단 신탁" 표시를 붙입니다.
class OracleTab extends StatefulWidget {
  const OracleTab({super.key, required this.c, required this.plan, required this.quota, required this.goTab});
  final TamraController c;
  final TamraOracleController plan;
  final AiQuotaController quota;
  final ValueChanged<int> goTab;

  @override
  State<OracleTab> createState() => _OracleTabState();
}

class _OracleTabState extends State<OracleTab> {
  late final TextEditingController _note = TextEditingController(text: widget.c.note);

  @override
  void didUpdateWidget(OracleTab old) {
    super.didUpdateWidget(old);
    // 칩을 눌러 컨트롤러의 글이 바뀌었으면 입력칸도 맞춥니다(직접 친 글은 이미 같음).
    if (_note.text != widget.c.note) _note.text = widget.c.note;
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _ask() {
    final body = widget.c.oracleRequest();
    if (body != null) widget.plan.run(body);
  }

  void _again() {
    widget.c.resetOracle();
    widget.plan.clear();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final s = TamraStrings.of(c.lang);
    final steps = s.steps;
    return TamraPage(
      children: [
        TamraHeader(eyebrow: 'Myth & Tasting Oracle', title: s.oracleTitle, lead: s.oracleLead),
        for (var i = 0; i < steps.length; i++) ...[
          Text(steps[i].title, style: _stepStyle),
          const SizedBox(height: 10),
          for (final o in steps[i].options)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _OptionCard(
                emoji: stepEmoji[o.value] ?? '',
                name: o.name,
                sub: o.sub,
                selected: c.answers[stepKeys[i]] == o.value,
                onTap: () => c.pick(stepKeys[i], o.value),
              ),
            ),
          const SizedBox(height: 16),
        ],
        Text(s.noteLabel, style: _stepStyle),
        const SizedBox(height: 10),
        TextField(
          controller: _note,
          onChanged: c.setNote,
          minLines: 2,
          maxLines: 4,
          maxLength: planner.noteMax,
          decoration: InputDecoration(hintText: s.notePlaceholder),
        ),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final chip in s.noteChips)
            ActionChip(label: Text('+ $chip'), onPressed: () => c.addChip(chip)),
        ]),
        const SizedBox(height: 20),
        // 받는 중에 또 눌러도 컨트롤러가 늦게 온 앞 답을 버리므로 단추를 막지 않습니다.
        GradButton(label: '✦ ${s.oracleBtn}', onPressed: _ask, expand: true),
        AiBar(quota: widget.quota, s: s),
        if (c.needAll)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(s.need, textAlign: TextAlign.center, style: const TextStyle(color: TamraColors.wrong)),
          ),
        const SizedBox(height: 24),
        OraclePlanView(
          plan: widget.plan,
          c: c,
          onAgain: _again,
          onGoCourse: (id) {
            c.selectCourse(id);
            widget.goTab(2);
          },
        ),
      ],
    );
  }
}

const _stepStyle = TextStyle(color: TamraColors.gold, fontSize: 16, fontWeight: FontWeight.w700);

class _OptionCard extends StatelessWidget {
  const _OptionCard({required this.emoji, required this.name, required this.sub, required this.selected, required this.onTap});
  final String emoji;
  final String name;
  final String sub;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? const Color(0xFF1F2633) : TamraColors.surface2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TamraRadius.small),
          side: BorderSide(color: selected ? TamraColors.gold : TamraColors.line, width: selected ? 2 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(TamraRadius.small),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Text(emoji, style: const TextStyle(fontSize: 22)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(sub, style: const TextStyle(color: TamraColors.muted, fontSize: 13)),
                    ],
                  ),
                ),
                if (selected) const Icon(Icons.check_circle, color: TamraColors.gold),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
