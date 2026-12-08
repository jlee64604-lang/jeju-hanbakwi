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

/// AI 신탁 플래너: 풍미 · 풍경 · 페이스 세 가지 + STEP 4 바라는 조건(자유 문장).
/// STEP 4 가 비면 규칙 신탁(POST /tamra/oracle-rule, 로그인 · AI 없음),
/// 문장이 있으면 Gemini 가 문장을 알아듣고 탐라 아카이브 안에서만 짭니다(POST /tamra/oracle-chat).
/// 정보가 모자라면 입력창 아래에 되묻는 질문과 빠른 답을, 주제 밖이면 안내를 보여 줍니다.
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
  late TamraLang _lang = widget.c.lang;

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
    final body = widget.c.oracleRequest(asked: widget.plan.askedFor(widget.c.note));
    if (body != null) widget.plan.run(body);
  }

  /// 되묻기의 빠른 답: 입력창에 덧붙이고 바로 다시 신탁.
  void _reply(String text) {
    widget.c.addChip(text);
    _ask();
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
    if (c.lang != _lang) {
      // 언어를 바꾸면 규칙 신탁(무료)은 새 언어로 다시 받습니다. 그리는 중에는 상태를 바꿀 수 없어 다음 틀에서.
      _lang = c.lang;
      WidgetsBinding.instance.addPostFrameCallback((_) => widget.plan.relang(c.lang.serverKey));
    }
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
          keyboardType: TextInputType.text, // 여러 줄이어도 키보드 줄바꿈 키를 '완료'로
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(hintText: s.notePlaceholder),
        ),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final chip in s.noteChips)
            ActionChip(label: Text('+ $chip'), onPressed: () => c.addChip(chip)),
        ]),
        AiBar(quota: widget.quota, s: s),
        const SizedBox(height: 6),
        Text(s.notePrivacy, style: const TextStyle(color: TamraColors.muted, fontSize: 12)),
        _AskBack(plan: widget.plan, onReply: _reply),
        const SizedBox(height: 20),
        // 받는 중에 또 눌러도 컨트롤러가 늦게 온 앞 답을 버리므로 단추를 막지 않습니다.
        GradButton(label: '✦ ${s.oracleBtn}', onPressed: _ask, expand: true),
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

/// 입력창 바로 아래: 되묻는 질문 + 빠른 답(누르면 덧붙여 다시 신탁) · 주제 밖 안내. 문구는 서버가 사이트 언어로 줍니다.
class _AskBack extends StatelessWidget {
  const _AskBack({required this.plan, required this.onReply});
  final TamraOracleController plan;
  final ValueChanged<String> onReply;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: plan,
        builder: (context, _) {
          final d = plan.askBack;
          if (d == null) return const SizedBox.shrink();
          final question = d.type == 'question';
          return Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Semantics(
              liveRegion: true,
              child: TamraBox(
                color: TamraColors.surface,
                borderColor: question ? TamraColors.gold : TamraColors.line,
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${question ? '🔮' : 'ℹ️'} ${d.message}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    if (d.quickReplies.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Wrap(spacing: 8, runSpacing: 8, children: [
                        for (final r in d.quickReplies) ActionChip(label: Text(r), onPressed: () => onReply(r)),
                      ]),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      );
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
