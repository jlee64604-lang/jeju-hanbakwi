import 'package:flutter/material.dart';

/// 입력창 바깥을 누르면 키보드를 내립니다. MaterialApp.builder 로 앱 전체에 한 번만 씌웁니다.
/// translucent 라 버튼 · 목록 누르기는 그대로 동작합니다.
class DismissKeyboard extends StatelessWidget {
  const DismissKeyboard({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: child,
    );
  }
}
