import 'dart:convert';

import 'package:flutter/foundation.dart' show Factory;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// 웹에서 만든 TAMRA 3D 지도 페이지(`/tamra/map-embed.html`)를 띄우는 웹뷰.
///
/// 지도를 앱에서 다시 만들지 않고 웹 페이지를 그대로 씁니다(웹 지도 팝업과 같은 MapLibre · 핀).
/// 앱 → 지도: [state] 가 바뀔 때마다 `tamraApply(state)` 를 부릅니다. 지도 → 앱: 채널 `TamraMap` 의 JSON 메시지
/// (`ready` · `select` · `deselect` · `error`). 장소 · 로그인 · 저장은 앱이 맡고, 이 페이지는 서버를 부르지 않습니다.
class TamraMapView extends StatefulWidget {
  const TamraMapView({super.key, required this.url, required this.state, required this.onSelect, required this.onDeselect, required this.onError});

  final String url;
  final Map<String, dynamic> state;
  final ValueChanged<String> onSelect;
  final VoidCallback onDeselect;
  final VoidCallback onError;

  @override
  State<TamraMapView> createState() => _TamraMapViewState();
}

class _TamraMapViewState extends State<TamraMapView> {
  late final WebViewController _controller;
  bool _ready = false;
  String _sent = ''; // 마지막으로 지도에 보낸 상태(같으면 다시 보내지 않음)

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF0D1219))
      ..addJavaScriptChannel('TamraMap', onMessageReceived: (m) => _onMessage(m.message))
      ..loadRequest(Uri.parse(widget.url));
  }

  void _onMessage(String raw) {
    final Object? msg;
    try {
      msg = jsonDecode(raw);
    } catch (_) {
      return;
    }
    if (msg is! Map) return;
    switch (msg['type']) {
      case 'ready':
        _ready = true;
        _push();
      case 'select':
        final id = msg['id'];
        if (id is String) widget.onSelect(id);
      case 'deselect':
        widget.onDeselect();
      case 'error':
        widget.onError();
    }
  }

  void _push() {
    if (!_ready) return;
    final json = jsonEncode(widget.state);
    if (json == _sent) return;
    _sent = json;
    _controller.runJavaScript('window.tamraApply && window.tamraApply($json);');
  }

  @override
  void didUpdateWidget(TamraMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _push();
  }

  @override
  Widget build(BuildContext context) => WebViewWidget(
        controller: _controller,
        // 손가락 움직임을 바깥 화면이 아니라 지도가 먼저 받게 합니다(지도 돌리기 · 기울이기).
        gestureRecognizers: {Factory<OneSequenceGestureRecognizer>(() => EagerGestureRecognizer())},
      );
}
