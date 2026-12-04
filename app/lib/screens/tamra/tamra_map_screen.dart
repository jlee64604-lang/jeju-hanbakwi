import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../config.dart';
import '../../controllers/tamra_map_controller.dart';
import '../../models/tamra_board.dart';
import '../../tamra/tamra_content.dart';
import '../../tamra/tamra_map.dart' as m;
import '../../tamra/tamra_strings.dart';
import '../../theme.dart';
import '../../widgets/tamra_map_view.dart';
import '../consent_dialog.dart';
import 'tamra_widgets.dart';

/// 지도 그림을 만드는 함수. 실제 앱은 웹뷰([TamraMapView]), 테스트는 가짜를 넣습니다.
typedef MapViewBuilder = Widget Function(BuildContext context, Map<String, dynamic> state, ValueChanged<String> onSelect, VoidCallback onDeselect, VoidCallback onError);

/// TAMRA 3D 지도 화면(웹 "3D 지도로 보기"와 같은 모양): 위에 종류 칩, 가운데 3D 지도, 핀을 누르면 아래에 정보 카드,
/// 로그인하면 "다녀왔어요"를 계정에 저장합니다. 지도는 웹뷰, 장소 · 저장은 [TamraMapController].
class TamraMapScreen extends StatefulWidget {
  const TamraMapScreen({super.key, required this.lang, this.controller, this.mapBuilder, this.isWeb});
  final TamraLang lang;
  final TamraMapController? controller; // 테스트에서 넣음. 비우면 AppScope 로 만듭니다.
  final MapViewBuilder? mapBuilder;
  final bool? isWeb; // 비우면 kIsWeb

  @override
  State<TamraMapScreen> createState() => _TamraMapScreenState();
}

class _TamraMapScreenState extends State<TamraMapScreen> {
  TamraMapController? _c;
  bool _own = false;
  bool _libError = false;

  static const double _cardHeight = 330; // 정보 카드가 가리는 높이(지도가 그만큼 위로 비켜서 고름)

  bool get _web => widget.isWeb ?? kIsWeb;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c != null) return;
    if (widget.controller != null) {
      _c = widget.controller;
    } else {
      final scope = AppScope.of(context);
      _c = TamraMapController(api: scope.api, auth: scope.auth);
      _own = true;
    }
    if (!_web) _c!.ensureLoaded();
  }

  @override
  void dispose() {
    if (_own) _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = TamraStrings.of(widget.lang);
    final t = s.mapText;
    final c = _c!;
    // TAMRA 화면과 같은 어두운 테마(새 화면으로 열리면 앱 기본 테마가 되므로 다시 입힙니다).
    return Theme(
      data: buildTamraTheme(),
      child: Scaffold(
      appBar: AppBar(title: Text(t['title']!)),
      body: _web
          ? _WebNote(t: t)
          : ListenableBuilder(
              listenable: Listenable.merge([c, c.auth]),
              builder: (context, _) => Column(children: [
                _chips(c, t),
                Expanded(child: Stack(children: [
                  Positioned.fill(child: _map(c)),
                  Positioned.fill(child: _state(c, t, s)),
                  if (c.selectedPlace == null && c.status == MapStatus.done && !_libError)
                    Positioned(left: 12, right: 12, bottom: 40, child: _Hint(text: t['hint']!)),
                  if (c.selectedPlace != null)
                    Positioned(left: 8, right: 8, bottom: 8, child: _PlaceCard(c: c, place: c.selectedPlace!, t: t, lang: widget.lang, maxHeight: _cardHeight)),
                ])),
                if (c.safety.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 12), child: Text(c.safety, style: const TextStyle(color: TamraColors.muted, fontSize: 11.5, height: 1.5))),
              ]),
            ),
      ),
    );
  }

  Widget _chips(TamraMapController c, Map<String, String> t) {
    if (c.status != MapStatus.done) return const SizedBox.shrink();
    final count = c.loggedIn ? t['count']!.replaceAll('{n}', '${c.visitedCount}').replaceAll('{total}', '${c.places.length}') : '';
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            TamraFilter(label: t['all']!, selected: c.kind.isEmpty, onTap: () => c.setKind('')),
            for (final k in c.kinds)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: TamraFilter(label: '${m.mapKindEmoji[k]} ${t['k_$k']}', selected: c.kind == k, tone: Color(0xFF000000 | m.mapKindColors[k]!), onTap: () => c.setKind(k)),
              ),
          ]),
        ),
        if (count.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6, left: 4), child: Text(count, style: const TextStyle(color: TamraColors.light, fontWeight: FontWeight.w700, fontSize: 13))),
      ]),
    );
  }

  Widget _map(TamraMapController c) {
    final state = m.mapViewState(places: c.places, visited: c.visited, kind: c.kind, selected: c.selected, padBottom: _cardHeight);
    final build = widget.mapBuilder ??
        (context, st, onSelect, onDeselect, onError) =>
            TamraMapView(url: m.tamraMapEmbedUrl(Config.webUrl), state: st, onSelect: onSelect, onDeselect: onDeselect, onError: onError);
    return build(context, state, c.select, c.clearSelected, () => setState(() => _libError = true));
  }

  /// 불러오는 중 · 오류 · 종류에 장소 없음 · 지도 도구 오류. 서버가 꺼져 있어도 화면은 그대로입니다.
  Widget _state(TamraMapController c, Map<String, String> t, TamraStrings s) {
    Widget box(Widget child) => Center(child: Padding(padding: const EdgeInsets.all(24), child: child));
    if (_libError) return box(TamraStateBox(error: true, message: t['libFail']!));
    switch (c.status) {
      case MapStatus.idle:
      case MapStatus.loading:
        return IgnorePointer(child: box(TamraLoadingBox(indicatorKey: const Key('mapSpinner'), message: t['loading']!)));
      case MapStatus.error:
        return box(TamraStateBox(error: true, message: t['loadFail']!, action: OutlinedButton(onPressed: c.load, child: Text(s.retryLoad))));
      case MapStatus.done:
        return c.shown.isEmpty ? IgnorePointer(child: box(TamraStateBox(message: t['empty']!))) : const SizedBox.shrink();
    }
  }
}

class _Hint extends StatelessWidget {
  const _Hint({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(color: const Color(0xD10D1219), borderRadius: BorderRadius.circular(12), border: Border.all(color: TamraColors.line)),
          child: Text(text, style: const TextStyle(color: TamraColors.muted, fontSize: 12, height: 1.4)),
        ),
      );
}

/// 웹 빌드(Vercel)에서는 웹뷰가 앱과 메시지를 주고받지 못해, 웹 지도를 새 창으로 열어 줍니다.
class _WebNote extends StatelessWidget {
  const _WebNote({required this.t});
  final Map<String, String> t;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(t['webNote']!, textAlign: TextAlign.center, style: const TextStyle(color: TamraColors.muted, height: 1.6)),
            const SizedBox(height: 16),
            FilledButton(onPressed: () => openExternal(Uri.parse(m.tamraWebUrl(Config.webUrl))), child: Text(t['webOpen']!)),
          ]),
        ),
      );
}

/// 고른 장소의 정보 카드. 로그인했으면 "다녀왔어요", 아니면 로그인 안내.
class _PlaceCard extends StatelessWidget {
  const _PlaceCard({required this.c, required this.place, required this.t, required this.lang, required this.maxHeight});
  final TamraMapController c;
  final BoardPlace place;
  final Map<String, String> t;
  final TamraLang lang;
  final double maxHeight;

  Widget _row(String label, String? value) => (value == null || value.isEmpty)
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Text.rich(TextSpan(children: [
            TextSpan(text: '$label ', style: const TextStyle(fontWeight: FontWeight.w700)),
            TextSpan(text: value, style: const TextStyle(color: TamraColors.muted)),
          ]), style: const TextStyle(fontSize: 12.5, height: 1.4)),
        );

  @override
  Widget build(BuildContext context) {
    final on = c.visited.contains(place.id);
    final s = TamraStrings.of(lang);
    final color = Color(0xFF000000 | (m.mapKindColors[place.kind] ?? 0xe6b762));
    final src = place.sources.where((x) => x.url != null).firstOrNull;
    final status = place.status == null ? null : s.brewStatus[place.status!];
    return Card(
      key: const Key('mapPlaceCard'),
      margin: EdgeInsets.zero,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(t['k_${place.kind}'] ?? place.kind, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700))),
              IconButton(key: const Key('mapCardClose'), tooltip: t['close'], icon: const Icon(Icons.close, size: 20), onPressed: c.clearSelected),
            ]),
            Text(place.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(place.summary, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, height: 1.5)), // 길면 줄여서 아래 단추가 가려지지 않게
            const SizedBox(height: 4),
            _row(t['addr']!, place.address.isEmpty ? null : place.address + (place.approx ? ' (${t['approx']})' : '')),
            _row(t['hours']!, place.hours),
            _row(t['tel']!, place.tel),
            _row(t['visit']!, status),
            _row(t['best']!, place.highlight),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
              if (c.loggedIn)
                FilledButton(key: const Key('mapVisitButton'), onPressed: () => c.toggleVisit(place.id), child: Text(on ? t['unmark']! : t['mark']!))
              else if (c.auth.configured) ...[
                Text(t['needLogin']!, style: const TextStyle(color: TamraColors.muted, fontSize: 12)),
                OutlinedButton(key: const Key('mapLoginButton'), onPressed: () => signInWithConsent(context, lang), child: Text(t['login']!)),
              ] else
                Text(t['noLogin']!, style: const TextStyle(color: TamraColors.muted, fontSize: 12)),
              OutlinedButton(onPressed: () => openExternal(m.googleMapsUri(place.lat, place.lng)), child: Text('📍 ${t['openMap']}')),
              if (place.tel != null && place.tel!.isNotEmpty) OutlinedButton(onPressed: () => openExternal(Uri(scheme: 'tel', path: place.tel!.replaceAll(RegExp(r'[^0-9+]'), ''))), child: const Text('📞')),
              if (src != null) OutlinedButton(onPressed: () => openExternal(Uri.parse(src.url!)), child: Text('${t['src']} ↗')),
            ]),
            if (c.saveError) Padding(padding: const EdgeInsets.only(top: 6), child: Text(t['saveFail']!, key: const Key('mapSaveFail'), style: const TextStyle(color: TamraColors.wrong, fontSize: 12))),
          ]),
        ),
      ),
    );
  }
}
