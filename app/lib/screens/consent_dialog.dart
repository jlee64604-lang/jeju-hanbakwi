import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../config.dart';
import '../tamra/tamra_content.dart';
import '../tamra/tamra_strings.dart';
import '../theme.dart';
import 'tamra/tamra_widgets.dart' show openExternal;

/// 구글 로그인 단추가 누르는 문: 개인정보 동의를 (이 방침 버전으로) 받은 적이 없으면 동의 창을 띄우고, 동의하면 구글로 갑니다.
/// TAMRA 의 로그인 단추와 "내 여행" 화면이 함께 씁니다. [lang] 은 창의 언어입니다.
Future<void> signInWithConsent(BuildContext context, TamraLang lang) {
  final auth = AppScope.of(context).auth;
  return auth.signInWithConsent(() => showConsentDialog(context, TamraStrings.of(lang)));
}

/// 동의 창. "동의하고 구글로 계속"을 누르면 true, 그 밖(동의하지 않음 · 바깥을 눌러 닫기)이면 false.
Future<bool> showConsentDialog(BuildContext context, TamraStrings s) async {
  final agreed = await showDialog<bool>(context: context, builder: (_) => _ConsentDialog(s: s));
  return agreed ?? false;
}

class _ConsentDialog extends StatefulWidget {
  const _ConsentDialog({required this.s});
  final TamraStrings s;

  @override
  State<_ConsentDialog> createState() => _ConsentDialogState();
}

class _ConsentDialogState extends State<_ConsentDialog> {
  bool _agree = false;
  bool _adult = false;

  @override
  Widget build(BuildContext context) {
    final t = widget.s.consentText;
    return AlertDialog(
      title: Text('🛡️ ${t['title']}'),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final n in ['1', '2', '3'])
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t['k$n']!, style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(t['v$n']!, style: const TextStyle(color: TamraColors.muted, height: 1.45)),
                ]),
              ),
            InkWell(
              onTap: () => openExternal(Uri.parse('${Config.webUrl}/privacy')),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text('${t['full']} ↗', style: const TextStyle(color: TamraColors.light, decoration: TextDecoration.underline)),
              ),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _agree,
              onChanged: (v) => setState(() => _agree = v ?? false),
              title: Text(t['agree']!, style: const TextStyle(fontSize: 14)),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _adult,
              onChanged: (v) => setState(() => _adult = v ?? false),
              title: Text(t['adult']!, style: const TextStyle(fontSize: 14)),
            ),
            Text(t['note']!, style: const TextStyle(color: TamraColors.muted, fontSize: 12.5)),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(t['no']!)),
        FilledButton(onPressed: _agree && _adult ? () => Navigator.pop(context, true) : null, child: Text(t['yes']!)),
      ],
    );
  }
}
