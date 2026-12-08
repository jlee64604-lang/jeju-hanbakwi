import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../controllers/ai_quota_controller.dart';
import '../../tamra/tamra_content.dart';
import '../../tamra/tamra_planner.dart' as planner;
import '../../tamra/tamra_strings.dart';
import '../../theme.dart';
import '../consent_dialog.dart';
import '../settings_screen.dart';

/// 머리말 오른쪽 계정 메뉴 — 웹 머리말과 같은 모양.
/// 로그아웃 상태면 "로그인" 단추, 로그인 후에는 이니셜 동그라미 → 이메일 · 남은 횟수 · 내 AI 키 설정 · 로그아웃.
/// 로그인 설정이 없는 빌드(auth.configured == false)에서는 아무것도 그리지 않습니다.
class AccountMenu extends StatelessWidget {
  const AccountMenu({super.key, required this.quota, required this.s, required this.lang});
  final AiQuotaController quota;
  final TamraStrings s;
  final TamraLang lang;

  @override
  Widget build(BuildContext context) {
    final auth = AppScope.of(context).auth;
    if (!auth.configured) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: Listenable.merge([auth, quota]),
      builder: (context, _) {
        if (!auth.loggedIn) {
          return TextButton(
            key: const Key('acct-login'),
            onPressed: () => signInWithConsent(context, lang),
            style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8), minimumSize: const Size(0, 36)),
            child: Text(s.acctLogin, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          );
        }
        final email = auth.email ?? '';
        final initial = email.isEmpty ? '?' : email.characters.first.toUpperCase();
        return PopupMenuButton<String>(
          key: const Key('acct-avatar'),
          tooltip: s.acctSignedIn,
          onSelected: (v) {
            if (v == 'key') SettingsScreen.open(context);
            if (v == 'logout') auth.signOut();
          },
          itemBuilder: (_) => [
            PopupMenuItem<String>(
              enabled: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.acctSignedIn, style: const TextStyle(fontSize: 11, color: TamraColors.muted)),
                  Text(email, key: const Key('acct-email'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  Text(_quotaText(), style: const TextStyle(fontSize: 12, color: TamraColors.muted)),
                ],
              ),
            ),
            const PopupMenuDivider(),
            PopupMenuItem<String>(value: 'key', child: Text('🔑 ${s.acctKeySettings}')),
            PopupMenuItem<String>(value: 'logout', child: Text(s.consentText['logout'] ?? '')),
          ],
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: CircleAvatar(
              radius: 14,
              backgroundColor: TamraColors.gold,
              child: Text(initial, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Colors.black)),
            ),
          ),
        );
      },
    );
  }

  String _quotaText() {
    final v = quota.view;
    return switch (v.kind) {
      planner.QuotaKind.own => s.aiOwnKey,
      planner.QuotaKind.free => s.aiFree(v.remaining, v.limit),
      planner.QuotaKind.out => s.aiFreeOut,
      _ => '',
    };
  }
}
