import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../app_scope.dart';
import '../theme.dart';
import '../widgets/usage_panel.dart';

/// 설정 화면. "내 AI 키"와 "내 AI 사용량" 두 묶음입니다.
/// 키를 다루는 일은 [AiKeyStore] 가 하고, 이 화면은 그리기와 서버 확인 요청만 맡습니다.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  static Future<void> open(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _input = TextEditingController();
  String? _error; // 저장하지 못한 까닭
  String? _status; // 저장 · 확인 결과 안내
  bool _statusGood = true;
  bool _checking = false;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final store = AppScope.of(context).aiKey;
    final error = await store.save(_input.text);
    if (!mounted) return;
    setState(() {
      _error = error;
      if (error == null) {
        _input.clear(); // 저장한 키는 입력칸에 남기지 않습니다
        _status = '저장했어요. 키 확인을 누르면 쓸 수 있는 키인지 볼 수 있어요.';
        _statusGood = true;
      }
    });
  }

  Future<void> _check() async {
    final scope = AppScope.of(context);
    final key = scope.aiKey.key;
    if (key == null) return;
    setState(() => _checking = true);
    String message;
    bool ok;
    try {
      final result = await scope.api.checkAiKey(key);
      ok = result.ok;
      message = result.message;
    } on ApiException catch (e) {
      ok = false;
      message = e.message;
    }
    if (!mounted) return;
    setState(() {
      _checking = false;
      _status = message;
      _statusGood = ok;
    });
  }

  Future<void> _clear() async {
    await AppScope.of(context).aiKey.clear();
    if (!mounted) return;
    setState(() {
      _status = null;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final store = scope.aiKey;
    return Scaffold(
      appBar: AppBar(title: const Text('설정')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('내 AI 키', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              const Text(
                // 웹(AiKeySettings)과 같은 문구. 앱은 키를 기기 보안 저장소에 두므로 "브라우저"를 "기기"로 씁니다.
                'AI 기능(AI 신탁 플래너 · AI 일정)은 로그인하면 하루 무료로 몇 번 쓸 수 있어요. 무료 횟수를 다 쓴 뒤에는 내 키로 계속 이용할 수 있어요.\n'
                '입력한 키는 이 기기에만 저장되며 타무라 서버에는 저장되지 않아요. 사용 요금은 본인 Google 계정 기준으로 적용돼요.\n'
                '키는 Google AI Studio 의 API keys 화면에서 Create API key 를 누르면 만들 수 있어요.',
                style: TextStyle(color: AppColors.muted, height: 1.6),
              ),
              const SizedBox(height: 16),
              if (store.hasKey) ...[
                Text('저장된 키: ${store.masked}'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _checking ? null : _check,
                      icon: const Icon(Icons.check_circle_outline),
                      label: Text(_checking ? '확인하는 중...' : '키 확인'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _clear,
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('키 지우기'),
                    ),
                  ],
                ),
              ] else ...[
                TextField(
                  controller: _input,
                  obscureText: true, // 화면에 글자가 보이지 않게
                  enableSuggestions: false,
                  autocorrect: false,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    labelText: 'Gemini API 키',
                    hintText: 'AIza...',
                    errorText: _error,
                    errorMaxLines: 3,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
                  ),
                  onSubmitted: (_) => _save(),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton(onPressed: _save, child: const Text('저장')),
                ),
              ],
              if (_status != null) ...[
                const SizedBox(height: 12),
                Text(_status!, style: TextStyle(color: _statusGood ? AppColors.secondary : AppColors.primaryDark)),
              ],
              const Divider(height: 40),
              Text('내 AI 사용량', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              const Text(
                '로그인한 채로 AI 플래너를 쓴 횟수와 토큰 수입니다. 요청한 글이나 일정 내용은 기록하지 않습니다.',
                style: TextStyle(color: AppColors.muted, height: 1.6),
              ),
              const SizedBox(height: 12),
              // 로그인 · 로그아웃이 바뀌면 다시 그립니다.
              ListenableBuilder(
                listenable: scope.auth,
                builder: (context, _) => scope.auth.loggedIn
                    ? UsagePanel(load: (days) => scope.api.getMyAiUsage(days: days))
                    : const Text('로그인하면 내 사용량을 볼 수 있어요. (내 여행 탭에서 로그인)'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
