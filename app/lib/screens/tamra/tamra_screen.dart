import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../controllers/ai_quota_controller.dart';
import '../../controllers/tamra_archive_controller.dart';
import '../../controllers/tamra_controller.dart';
import '../../controllers/tamra_dialect_controller.dart';
import '../../controllers/tamra_menu_scan_controller.dart';
import '../../controllers/tamra_oracle_controller.dart';
import '../../controllers/tamra_translate_controller.dart';
import '../../controllers/tamra_travel_controller.dart';
import '../../tamra/photo_picker.dart';
import '../../tamra/tamra_content.dart';
import '../../tamra/tamra_storage.dart';
import '../../tamra/tamra_strings.dart';
import '../../theme.dart';
import '../../widgets/tamra_logo.dart';
import 'account_menu.dart';
import 'archive_tab.dart';
import 'brand_tab.dart';
import 'decoder_tab.dart';
import 'dialect_tab.dart';
import 'my_list_screen.dart';
import 'oracle_tab.dart';
import 'passport_tab.dart';
import 'tour_tab.dart';

/// TAMRA JEJU — 웹 web/public/tamra/index.html 을 앱으로 옮긴 화면.
/// 웹은 한 페이지를 아래로 내려 보지만, 휴대폰에서는 칸이 길어 위쪽 탭(브랜드 · 신탁 · 투어 · 디코더 · 아카이브 · 패스포트)으로 나눴습니다.
/// 머리말에는 언어(한국어 · 繁體中文 · EN)와 ★ 내 탐라 리스트(담은 수) 단추.
class TamraScreen extends StatefulWidget {
  const TamraScreen({super.key, this.storage, this.photoPicker = pickPhotoFromDevice});

  /// 메뉴판 사진을 고르는 방법. 테스트는 가짜를 넣습니다.
  final PhotoPicker photoPicker;

  /// 언어 · 스탬프 · 리스트를 둘 곳. 주지 않으면 기기 저장소(테스트는 메모리 저장소를 넣음).
  final TamraStorage? storage;

  @override
  State<TamraScreen> createState() => _TamraScreenState();
}

class _TamraScreenState extends State<TamraScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 7, vsync: this);
  late final TamraController _c = TamraController(storage: widget.storage ?? DeviceTamraStorage());
  TamraArchiveController? _archive;
  TamraDialectController? _dialect;
  TamraTravelController? _travel;
  TamraTranslateController? _translate;

  // AI 신탁 플래너 결과: 퀴즈로 짠 것(신탁 탭)과 담은 것으로 짠 것(내 탐라 리스트)을 따로 둡니다.
  TamraOracleController? _quizPlan;
  TamraOracleController? _listPlan;

  // AI 버튼 옆 한 줄(로그인 안내 · 남은 무료 횟수 · 내 키). 두 신탁 칸이 함께 씁니다.
  AiQuotaController? _quota;

  // 메뉴 디코더의 메뉴판 찍기(AI 신탁과 같은 무료 횟수를 씁니다).
  TamraMenuScanController? _menuScan;

  @override
  void initState() {
    super.initState();
    _c.load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // api 는 AppScope 에서 꺼내야 해서 initState 가 아니라 여기서 한 번만 만듭니다.
    if (_archive == null) {
      final scope = AppScope.of(context);
      final api = scope.api;
      _archive = TamraArchiveController(api: api);
      _archive!.load();
      _archive!.loadBreweries();
      _dialect = TamraDialectController(api: api)..load();
      _travel = TamraTravelController(api: api);
      _quota = AiQuotaController(api: api, auth: scope.auth, aiKey: scope.aiKey)..refresh();
      // 신탁을 받을 때마다(성공이면 1회 줄었을 수 있음) 남은 횟수를 다시 받습니다.
      _quizPlan = TamraOracleController(api: api, onFinished: _quota!.refresh);
      _listPlan = TamraOracleController(api: api, onFinished: _quota!.refresh);
      _menuScan = TamraMenuScanController(api: api, onFinished: _quota!.refresh);
      _translate = TamraTranslateController(api: api, onFinished: _quota!.refresh, recorder: scope.recorderFactory?.call());
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    _c.dispose();
    _archive?.dispose();
    _dialect?.dispose();
    _travel?.dispose();
    _translate?.dispose();
    _quizPlan?.dispose();
    _listPlan?.dispose();
    _menuScan?.dispose();
    _quota?.dispose();
    super.dispose();
  }

  void _goTab(int index) => _tabs.animateTo(index);

  @override
  Widget build(BuildContext context) {
    final archive = _archive!;
    return Theme(
      data: buildTamraTheme(),
      child: ListenableBuilder(
        listenable: Listenable.merge([_c, archive]),
        builder: (context, _) {
          final s = TamraStrings.of(_c.lang);
          return Scaffold(
            appBar: AppBar(
              titleSpacing: 16,
              title: const _Logo(),
              actions: [
                _LangMenu(c: _c),
                AccountMenu(quota: _quota!, s: s, lang: _c.lang),
                Padding(padding: const EdgeInsets.only(right: 12), child: _MyListButton(c: _c, s: s, plan: _listPlan!, quota: _quota!, goTab: _goTab)),
              ],
              bottom: TabBar(
                controller: _tabs,
                isScrollable: true,
                tabs: [
                  for (final label in [s.navBrand, s.navOracle, s.navTour, s.navDecoder, s.navArchive, s.dialectText['nav']!, s.navPassport]) Tab(text: label),
                ],
              ),
            ),
            body: Column(
              children: [
                Container(
                  width: double.infinity,
                  color: const Color(0xFF1D1A14),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Text(s.notice, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFF1D8A8), fontSize: 12)),
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabs,
                    children: [
                      BrandTab(s: s, goTab: _goTab),
                      OracleTab(c: _c, plan: _quizPlan!, quota: _quota!, goTab: _goTab),
                      TourTab(c: _c),
                      DecoderTab(c: _c, scan: _menuScan!, quota: _quota!, pick: widget.photoPicker),
                      ArchiveTab(c: _c, archive: archive, goTab: _goTab),
                      DialectTab(s: s, lang: _c.lang, dialect: _dialect!, travel: _travel!, translate: _translate!, quota: _quota!),
                      PassportTab(c: _c),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(gradient: TamraColors.grad, borderRadius: BorderRadius.circular(10)),
          alignment: Alignment.center,
          child: const TamraLogoMark(height: 24), // 병 속 한라산(웹 머리글 로고와 같은 모양)
        ),
        const SizedBox(width: 10),
        const Flexible(
          child: Text(
            'TAMRA JEJU',
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: 1.5),
          ),
        ),
      ],
    );
  }
}

/// 언어 고르기. 머리말 폭이 좁아 세 단추 대신 지금 언어를 보여 주는 메뉴 하나로 줄였습니다.
class _LangMenu extends StatelessWidget {
  const _LangMenu({required this.c});
  final TamraController c;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<TamraLang>(
      tooltip: 'Language',
      initialValue: c.lang,
      onSelected: c.setLang,
      itemBuilder: (_) => [
        for (final l in TamraLang.values) CheckedPopupMenuItem(value: l, checked: l == c.lang, child: Text(l.label)),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.translate, size: 18, color: TamraColors.gold),
            const SizedBox(width: 4),
            Text(c.lang.label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}

/// ★ 내 여정 리스트 — 담은 수를 늘 보이게 하고, 누르면 리스트 화면으로.
class _MyListButton extends StatelessWidget {
  const _MyListButton({required this.c, required this.s, required this.plan, required this.quota, required this.goTab});
  final TamraController c;
  final TamraStrings s;
  final TamraOracleController plan;
  final AiQuotaController quota;
  final ValueChanged<int> goTab;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 600;
    return Semantics(
      button: true,
      label: '${s.myBtn} ${c.myList.length}',
      excludeSemantics: true,
      child: Material(
        color: TamraColors.light.withValues(alpha: 0.1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: TamraColors.light.withValues(alpha: 0.45)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => MyListScreen(c: c, plan: plan, quota: quota, goTab: goTab))),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('★', style: TextStyle(color: TamraColors.light, fontSize: 15)),
                if (wide) ...[
                  const SizedBox(width: 6),
                  Text(s.myBtn, style: const TextStyle(color: TamraColors.light, fontWeight: FontWeight.w900, fontSize: 14)),
                ],
                const SizedBox(width: 6),
                Container(
                  constraints: const BoxConstraints(minWidth: 24),
                  height: 22,
                  padding: const EdgeInsets.symmetric(horizontal: 7),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: TamraColors.light, borderRadius: BorderRadius.circular(99)),
                  child: Text('${c.myList.length}', style: const TextStyle(color: TamraColors.bg, fontSize: 13, fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
