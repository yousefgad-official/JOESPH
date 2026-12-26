
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/assistant/assistant_stream.dart';
import '../../core/assistant/assistant_context.dart';
import '../agent/agent_page.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/l10n/screens_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';
import '../../design/app_button.dart';
import '../../design/app_card.dart';
import '../../design/app_chip.dart';
import '../../design/app_dialog.dart';
import '../../design/app_scaffold.dart';
import '../../design/app_states.dart';
import '../../design/app_text_field.dart';
import '../../domain/models/assistant.dart';
import '../agent/agent_tabs.dart';

/// The assistant screen. JOESPH brings no key and pays for no API: the user
/// configures an OpenAI-compatible provider and the request goes straight there.
class AssistantPage extends ConsumerStatefulWidget {
  const AssistantPage({super.key, this.onOpenMore, this.onOpenSettings});

  final VoidCallback? onOpenMore;
  final VoidCallback? onOpenSettings;

  @override
  ConsumerState<AssistantPage> createState() => _AssistantPageState();
}

class _AssistantPageState extends ConsumerState<AssistantPage> {
  final TextEditingController _input = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final strings = context.strings;
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;

    final repository = ref.read(assistantRepositoryProvider);
    final config = ref.read(assistantConfigProvider).value;
    // Read the stored history before the insert: the stream has not emitted
    // the new message yet, so the question is appended to this snapshot.
    final priorHistory =
        ref.read(assistantMessagesProvider).value ?? const <AssistantMessage>[];
    await repository.addMessage('user', text);
    if (!mounted) return;
    _input.clear();

    if (config == null || !config.isConfigured) {
      await repository.addMessage(
        'assistant',
        strings.t(L.assistantNotConfigured),
      );
      return;
    }
    if (!config.isSecure) {
      await repository.addMessage(
        'assistant',
        strings.t(L.assistantHttpsOnly),
      );
      return;
    }

    setState(() => _sending = true);
    // The reply is stored as an empty message first and filled in as the
    // provider writes it: a spinner that hides the words until the end is the
    // same wait with less to read.
    final replyId = await repository.addMessage('assistant', '');
    final buffer = StringBuffer();
    var lastWrite = DateTime.fromMillisecondsSinceEpoch(0);

    Future<void> flush({bool force = false}) async {
      final now = DateTime.now();
      if (!force && now.difference(lastWrite).inMilliseconds < 120) return;
      lastWrite = now;
      await repository.updateMessage(replyId, buffer.toString());
    }

    await for (final chunk
        in streamAssistantReply(
          client: ref.read(httpClientProvider),
          config: config,
          history: priorHistory,
          question: text,
          system: _systemPrompt(),
        )) {
      if (chunk.failure != null) {
        final message = switch (chunk.failure!) {
          AssistantFailure.noKey => strings.t(L.assistantNeedsKey),
          AssistantFailure.badKey => strings.t(L.assistantBadKey),
          AssistantFailure.rateLimited => strings.t(L.assistantRateLimited),
          AssistantFailure.disconnected => strings.t(L.assistantOffline),
          AssistantFailure.provider => strings.t(L.assistantError),
        };
        buffer.write(buffer.isEmpty ? message : '\n\n$message');
        await flush(force: true);
        break;
      }
      buffer.write(chunk.text);
      await flush();
    }
    await flush(force: true);
    if (mounted) setState(() => _sending = false);
  }

  /// The context the switches allow. Read at send time, so a switch flipped a
  /// second ago is already in effect.
  String _systemPrompt() {
    final permissions =
        ref.read(agentPermissionsProvider).value ??
        const <AgentPermission, bool>{};
    final allowed = <AgentPermission>{
      for (final permission in AgentPermission.values)
        if (permissions[permission] ?? permission.defaultOn) permission,
    };
    final balances = ref.read(accountBalancesProvider).value ?? const [];
    final totalBalance = balances.fold<int>(
      0,
      (sum, balance) => sum + balance.balanceMinor,
    );
    final tasks = ref.read(tasksProvider).value ?? const [];
    final settings = ref.read(settingsProvider).value;
    return assistantSystemPrompt(
      permissions: allowed,
      isArabic: settings?.languageCode != 'en',
      currency: settings?.currency ?? 'EGP',
      totalBalanceMinor: totalBalance,
      todayTasks: [
        for (final task in tasks)
          if (!task.isDone) task.title,
      ],
    );
  }

  Future<void> _openSettings() async {
    final config =
        ref.read(assistantConfigProvider).value ?? const AssistantConfig();
    final saved = await showAppSheet<bool>(
      context,
      title: context.strings.t(L.assistantConfigure),
      subtitle: context.strings.t(S.aiLocalBody),
      child: _SettingsForm(config: config),
    );
    if (saved == true && mounted) {
      ref.invalidate(assistantConfigProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final messages =
        ref.watch(assistantMessagesProvider).value ?? const <AssistantMessage>[];
    final config = ref.watch(assistantConfigProvider).value;
    final configured = config?.isConfigured ?? false;

    return AppPage(
      scroll: false,
      bottomPadding: 0,
      header: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.t(S.aiTitle), style: text.headlineMedium),
                const SizedBox(height: 6),
                Row(
                  children: [
                    AppBadge(
                      label: s.t(configured ? S.aiConfigured : S.aiNotConfigured),
                      tone: configured
                          ? AppChipTone.success
                          : AppChipTone.neutral,
                      dot: true,
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (messages.isNotEmpty)
            AppIconButton(
              icon: Icons.delete_sweep_outlined,
              tone: AppIconButtonTone.surface,
              tooltip: s.t(S.aiClear),
              onPressed: () =>
                  ref.read(assistantRepositoryProvider).clearMessages(),
            ),
          const SizedBox(width: Space.s),
          AppIconButton(
            icon: Icons.tune_rounded,
            tone: AppIconButtonTone.surface,
            tooltip: s.t(L.assistantConfigure),
            onPressed: _openSettings,
          ),
          if (widget.onOpenMore != null) ...[
            const SizedBox(width: Space.s),
            AppIconButton(
              icon: Icons.grid_view_rounded,
              tone: AppIconButtonTone.surface,
              tooltip: s.t(S.moreTitle),
              onPressed: widget.onOpenMore,
            ),
          ],
        ],
      ),
      children: [
        Expanded(
          child: DefaultTabController(
            length: 3,
            child: Column(
              children: [
                TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  labelColor: c.brand,
                  unselectedLabelColor: c.textSecondary,
                  indicatorColor: c.brand,
                  tabs: [
                    Tab(text: s.t(S.navChat)),
                    Tab(text: s.t(S.agentPermissions)),
                    Tab(text: s.t(S.agentActivity)),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      Column(
                        children: [
                Expanded(
                  child: messages.isEmpty
                      ? ListView(
                          children: [
                            const SizedBox(height: Space.xl),
                            AppEmptyState(
                              icon: configured
                                  ? Icons.forum_outlined
                                  : Icons.key_outlined,
                              title: s.t(S.aiEmptyTitle),
                              message: s.t(S.aiEmptyBody),
                              actionLabel: s.t(S.aiSetup),
                              onAction: _openSettings,
                            ),
                            const SizedBox(height: Space.l),
                            for (final prompt in [
                              s.t(S.aiSuggest1),
                              s.t(S.aiSuggest2),
                              s.t(S.aiSuggest3),
                            ])
                              Padding(
                                padding: const EdgeInsets.only(bottom: Space.s),
                                child: GestureDetector(
                                  onTap: () {
                                    _input.text = prompt;
                                    _send();
                                  },
                                  child: AppCard(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: Space.l,
                                      vertical: Space.m,
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.auto_awesome_outlined,
                                          size: 16,
                                          color: c.brand,
                                        ),
                                        const SizedBox(width: Space.s),
                                        Expanded(
                                          child: Text(
                                            prompt,
                                            style: text.bodySmall?.copyWith(
                                              color: c.textSecondary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            const SizedBox(height: Space.l),
                            Row(
                              children: [
                                Icon(
                                  Icons.lock_outline_rounded,
                                  size: 13,
                                  color: c.textTertiary,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    s.t(S.aiLocalBody),
                                    style: text.labelSmall?.copyWith(
                                      color: c.textTertiary,
                                      letterSpacing: 0,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.only(top: Space.s),
                          itemCount: messages.length + (_sending ? 1 : 0),
                          separatorBuilder: (_, _) => const SizedBox(height: Space.s),
                          itemBuilder: (context, index) {
                            if (index >= messages.length) {
                              return _ThinkingBubble(label: s.t(S.aiThinking));
                            }
                            return _Bubble(message: messages[index]);
                          },
                        ),
                ),
                const SizedBox(height: Space.s),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: AppTextField(
                        label: s.t(S.aiHint),
                        showLabel: false,
                        hint: s.t(S.aiHint),
                        controller: _input,
                        maxLines: 4,
                        minLines: 1,
                        onSubmitted: (_) => _send(),
                        suffix: IconButton(
                          onPressed: _sending ? null : _send,
                          tooltip: s.t(S.aiSend),
                          icon: const Icon(Icons.send_rounded, size: 19),
                          color: c.brand,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Space.s),
                        ],
                      ),
                      const AgentPermissionsTab(),
                      const AgentActivityTab(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final AssistantMessage message;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final isUser = message.isUser;
    return Align(
      alignment: isUser
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.82,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: Space.l,
          vertical: Space.m,
        ),
        decoration: BoxDecoration(
          color: isUser ? c.primary : c.surface,
          borderRadius: BorderRadiusDirectional.only(
            topStart: const Radius.circular(Radii.lg),
            topEnd: const Radius.circular(Radii.lg),
            bottomStart: Radius.circular(isUser ? Radii.lg : Radii.xs),
            bottomEnd: Radius.circular(isUser ? Radii.xs : Radii.lg),
          ),
          border: isUser ? null : Border.all(color: c.border),
        ),
        child: Text(
          message.content,
          style: text.bodyMedium?.copyWith(
            color: isUser ? c.onPrimary : c.textPrimary,
            height: 1.6,
          ),
        ),
      ),
    );
  }
}

class _ThinkingBubble extends StatelessWidget {
  const _ThinkingBubble({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.l,
          vertical: Space.m,
        ),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: Radii.lgBorder,
          border: Border.all(color: c.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 12,
              height: 12,
              child: CircularProgressIndicator(strokeWidth: 2, color: c.brand),
            ),
            const SizedBox(width: Space.s),
            Text(
              label,
              style: text.bodySmall?.copyWith(color: c.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

/// The provider form. The key field is obscured and never leaves the device
/// except in the request to the provider the user named.
class _SettingsForm extends ConsumerStatefulWidget {
  const _SettingsForm({required this.config});

  final AssistantConfig config;

  @override
  ConsumerState<_SettingsForm> createState() => _SettingsFormState();
}

class _SettingsFormState extends ConsumerState<_SettingsForm> {
  late final TextEditingController _base = TextEditingController(
    text: widget.config.baseUrl,
  );
  late final TextEditingController _model = TextEditingController(
    text: widget.config.model,
  );
  late final TextEditingController _key = TextEditingController(
    text: widget.config.apiKey,
  );
  String? _error;

  @override
  void dispose() {
    _base.dispose();
    _model.dispose();
    _key.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final strings = context.strings;
    final candidate = AssistantConfig(
      baseUrl: _base.text,
      model: _model.text,
      apiKey: _key.text,
    );
    if (candidate.baseUrl.trim().isNotEmpty && !candidate.isSecure) {
      setState(() => _error = strings.t(L.assistantHttpsOnly));
      return;
    }
    await ref.read(assistantRepositoryProvider).saveConfig(candidate);
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTextField(
          label: strings.t(L.assistantBaseUrl),
          hint: 'https://api.example.com/v1',
          controller: _base,
          keyboardType: TextInputType.url,
        ),
        const SizedBox(height: Space.s),
        // Fills the two fields that have one right answer, so the user pastes
        // a key and nothing else.
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () {
              _base.text = AssistantConfig.geminiBaseUrl;
              _model.text = AssistantConfig.geminiModel;
            },
            icon: const Icon(Icons.auto_awesome_outlined, size: 16),
            label: Text(strings.t(L.assistantGeminiPreset)),
          ),
        ),
        const SizedBox(height: Space.s),
        AppTextField(
          label: strings.t(L.assistantModel),
          hint: 'model-name',
          controller: _model,
        ),
        const SizedBox(height: Space.l),
        AppTextField(
          label: strings.t(L.assistantKey),
          hint: '••••••••',
          controller: _key,
          obscure: true,
        ),
        if (_error != null) ...[
          const SizedBox(height: Space.s),
          Text(
            _error!,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: c.danger,
            ),
          ),
        ],
        const SizedBox(height: Space.m),
        // What leaves the device, and who bills it. The merge that rebuilt
        // this sheet dropped it, and the note is the only place the user is
        // told that the last ten messages travel with every question.
        Text(
          strings.t(L.assistantContextNote),
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: Space.m),
        Text(
          strings.t(L.assistantKeyNote),
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: Space.l),
        AppButton(
          label: strings.t(L.save),
          expanded: true,
          onPressed: _save,
        ),
      ],
    );
  }
}
