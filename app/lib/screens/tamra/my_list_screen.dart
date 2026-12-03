import 'package:flutter/material.dart';

import '../../controllers/ai_quota_controller.dart';
import '../../controllers/tamra_controller.dart';
import '../../controllers/tamra_oracle_controller.dart';
import '../../models/tamra.dart';
import '../../tamra/tamra_content.dart';
import '../../tamra/tamra_planner.dart' as planner;
import '../../tamra/tamra_strings.dart';
import '../../theme.dart';
import 'ai_bar.dart';
import 'oracle_plan_view.dart';
import 'tamra_dialogs.dart';
import 'tamra_widgets.dart';

/// ★ 내 탐라 리스트: 아카이브에서 담은 곳. 한 줄마다 주문 카드 · 기사님 카드 · 코스 길찾기,
/// 아래에는 "내 탐라 리스트로 코스 짜기"(담은 곳만으로 AI 신탁 플래너)와 구글 지도 한 주소로 여는 단추.
/// 머리말의 ★ 단추로 여는 새 화면이라 TAMRA 테마를 여기서 다시 씌웁니다(새 화면은 앞 화면의 Theme 을 물려받지 않음).
class MyListScreen extends StatelessWidget {
  const MyListScreen({super.key, required this.c, required this.plan, required this.quota, required this.goTab});
  final TamraController c;

  /// 담은 것으로 짠 신탁 결과(TAMRA 화면이 들고 있어서 리스트를 닫았다 열어도 남음).
  final TamraOracleController plan;

  /// AI 버튼 옆 한 줄(로그인 안내 · 남은 무료 횟수).
  final AiQuotaController quota;

  /// 결과의 "수호신 코스 보기" → 이 화면을 닫고 TAMRA 화면의 투어 탭으로.
  final ValueChanged<int> goTab;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: buildTamraTheme(),
      child: ListenableBuilder(
        listenable: c,
        builder: (context, _) {
          final s = TamraStrings.of(c.lang);
          return Scaffold(
            appBar: AppBar(title: Text('${s.myTitle} (${c.myList.length})')),
            body: TamraPage(
              children: [
                const Eyebrow('My Tamra List'),
                const SizedBox(height: 6),
                Text(s.myLead, style: const TextStyle(color: TamraColors.muted)),
                const SizedBox(height: 16),
                if (c.myList.isEmpty)
                  TamraStateBox(message: s.myEmpty)
                else ...[
                  for (final x in c.myList) _Row(x: x, c: c, s: s),
                  const SizedBox(height: 8),
                  _Actions(c: c, s: s, plan: plan),
                  AiBar(quota: quota, s: s),
                  const SizedBox(height: 20),
                  OraclePlanView(
                    plan: plan,
                    c: c,
                    onGoCourse: (id) {
                      c.selectCourse(id);
                      Navigator.of(context).pop();
                      goTab(2);
                    },
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.x, required this.c, required this.s});
  final TamraSaved x;
  final TamraController c;
  final TamraStrings s;

  @override
  Widget build(BuildContext context) {
    final name = x.name.pick(c.lang.serverKey);
    final course = courseById(x.course);
    final ko = c.lang == TamraLang.ko;
    final Widget action;
    if (x.category == 'food' || x.category == 'spirit') {
      action = _Mini(
        label: s.myOrder,
        onTap: () => showPaperCard(
          context,
          s: s,
          lang: c.lang,
          forText: s.orderFor,
          order: OrderSpec(korean: x.name.ko, unit: orderUnits[x.category]!),
          meaning: ko ? '' : '${s.orderMeaning(x.name.ko)} ($name)',
        ),
      );
    } else if (x.category == 'place') {
      action = _Mini(
        label: s.myTaxi,
        onTap: () => showPaperCard(
          context,
          s: s,
          lang: c.lang,
          forText: s.taxiFor,
          big: planner.taxiLine(x.name.ko),
          meaning: ko ? '' : '${s.meaningLabel}: $name',
        ),
      );
    } else {
      // 신화는 지도에 찍을 곳이 아니라서 그 신의 코스 길찾기 카드로 잇습니다.
      action = _Mini(
        label: s.myCourse,
        onTap: () {
          c.selectCourse(x.course);
          showLastMile(context, c);
        },
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TamraBox(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 8,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 160),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(
                    '${s.cats[x.category] ?? ''}${course != null ? ' · ${course.emoji} ${course.text(c.lang).deity}' : ''}',
                    style: const TextStyle(color: TamraColors.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
            Wrap(spacing: 6, runSpacing: 6, children: [
              action,
              Semantics(
                label: '${s.myRemove}: $name',
                excludeSemantics: true,
                child: _Mini(label: '✕ ${s.myRemove}', muted: true, onTap: () => c.remove(x.id)),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

class _Mini extends StatelessWidget {
  const _Mini({required this.label, required this.onTap, this.muted = false});
  final String label;
  final VoidCallback onTap;
  final bool muted;

  @override
  Widget build(BuildContext context) => OutlinedButton(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          minimumSize: Size.zero,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          foregroundColor: muted ? TamraColors.muted : TamraColors.ink,
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
        onPressed: onTap,
        child: Text(label),
      );
}

class _Actions extends StatelessWidget {
  const _Actions({required this.c, required this.s, required this.plan});
  final TamraController c;
  final TamraStrings s;
  final TamraOracleController plan;

  void _plan() {
    final body = c.listRequest();
    if (body != null) plan.run(body);
  }

  @override
  Widget build(BuildContext context) {
    final maps = planner.mapsUrl(c.myList);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(spacing: 10, runSpacing: 10, children: [
          GradButton(label: s.myPlanBtn, onPressed: _plan),
          if (maps.url != null) GradButton(label: '${s.myMaps(maps.count)} ↗', onPressed: () => openExternal(maps.url!)),
          OutlinedButton(onPressed: c.clearList, child: Text(s.myClear)),
        ]),
        const SizedBox(height: 10),
        Text(
          '${s.myPlanNote} ${s.myMapsNote}${maps.skipped > 0 ? ' ${s.myMapsSkipped(maps.skipped)}' : ''}',
          style: const TextStyle(color: TamraColors.muted, fontSize: 12.5),
        ),
      ],
    );
  }
}
