import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../controllers/ai_quota_controller.dart';
import '../../tamra/tamra_planner.dart' as planner;
import '../../tamra/tamra_strings.dart';
import '../../theme.dart';
import '../consent_dialog.dart';
import '../settings_screen.dart';

/// AI 버튼 옆 한 줄: 로그인 안내 · "무료 이용 n/5회 남음" · "내 API 키로 이용 중" · 다 썼을 때 내 키 설정으로.
/// 신탁 탭과 내 탐라 리스트가 함께 씁니다. 아카이브 등 나머지 기능은 로그인 없이 그대로 씁니다.
class AiBar extends StatelessWidget {
  const AiBar({super.key, required this.quota, required this.s});
  final AiQuotaController quota;
  final TamraStrings s;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: quota,
      builder: (context, _) {
        final v = quota.view;
        final Widget child = switch (v.kind) {
          planner.QuotaKind.login => quota.auth.configured
              ? _line('🔒 ${s.aiNeedLogin}', LoginLink(s: s))
              : _line('🔒 ${s.aiLoginOff}', null),
          planner.QuotaKind.own => _line('🔑 ${s.aiOwnKey}', null),
          planner.QuotaKind.free => _line('✨ ${s.aiFree(v.remaining, v.limit)}', null),
          planner.QuotaKind.out => _line('⏳ ${s.aiFreeOut}', OwnKeyLink(s: s)),
          planner.QuotaKind.unknown => const SizedBox.shrink(),
        };
        return Semantics(liveRegion: true, child: child);
      },
    );
  }

  Widget _line(String text, Widget? action) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            Text(text, style: const TextStyle(color: TamraColors.muted, fontSize: 13.5)),
            if (action != null) action,
            if (quota.auth.loggedIn)
              TextButton(
                onPressed: quota.auth.signOut,
                style: TextButton.styleFrom(visualDensity: VisualDensity.compact, foregroundColor: TamraColors.muted),
                child: Text(s.consentText['logout']!),
              ),
          ],
        ),
      );
}

/// AI 요청이 규칙에 막혔을 때의 안내와 다음 행동. 로그인 → 로그인 단추, 횟수 다 씀 → 내 키 설정, 분당 제한 · 봇 확인 → 다시 시도.
class AiBlockNotice extends StatelessWidget {
  const AiBlockNotice({super.key, required this.block, required this.wait, required this.s, required this.onRetry});
  final planner.AiBlock block;
  final int wait;
  final TamraStrings s;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final configured = AppScope.of(context).auth.configured;
    final message = switch (block) {
      planner.AiBlock.login => configured ? s.aiLogin : s.aiLoginOff,
      planner.AiBlock.quotaOut => s.aiQuotaOut,
      planner.AiBlock.slowDown => s.aiSlowDown(wait),
      planner.AiBlock.botCheck => s.aiBotCheck,
      planner.AiBlock.blocked => s.aiBlocked,
    };
    final Widget? action = switch (block) {
      planner.AiBlock.login => configured ? LoginLink(s: s) : null,
      planner.AiBlock.quotaOut => OwnKeyLink(s: s),
      planner.AiBlock.slowDown || planner.AiBlock.botCheck => OutlinedButton(onPressed: onRetry, child: Text(s.planRetry)),
      planner.AiBlock.blocked => null,
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: TamraColors.surface,
          borderRadius: BorderRadius.circular(TamraRadius.small),
          border: Border.all(color: TamraColors.gold.withValues(alpha: 0.5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message, style: const TextStyle(color: TamraColors.ink, height: 1.5)),
            if (action != null) ...[const SizedBox(height: 10), action],
          ],
        ),
      ),
    );
  }
}

/// 구글 로그인 단추(앱은 브라우저로 나갔다가 딥링크로 돌아옵니다).
class LoginLink extends StatelessWidget {
  const LoginLink({super.key, required this.s});
  final TamraStrings s;

  @override
  Widget build(BuildContext context) => OutlinedButton(
        onPressed: () => signInWithConsent(context, s.lang),
        child: Text(s.aiLoginBtn),
      );
}

/// "내 Gemini API 키로 계속 이용하기" → 앱의 설정 화면(내 AI 키).
class OwnKeyLink extends StatelessWidget {
  const OwnKeyLink({super.key, required this.s});
  final TamraStrings s;

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: () => SettingsScreen.open(context),
        child: Text('🔑 ${s.aiUseOwnKey} →', style: const TextStyle(color: TamraColors.gold, fontWeight: FontWeight.w700)),
      );
}
