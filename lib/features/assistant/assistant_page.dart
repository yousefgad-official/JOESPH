import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/theme/tokens.dart';
import '../common/toast.dart';
import '../../domain/models/assistant.dart';
import '../common/page_scaffold.dart';
import '../common/section_card.dart';

/// The assistant screen. JOESPH brings no key and pays for no API: the user
/// configures an OpenAI-compatible provider and the request goes straight there.
class AssistantPage extends ConsumerStatefulWidget {
  const AssistantPage({super.key});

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

    if (!mounted) return;
    setState(() => _sending = true);
    try {
      final history = ref.read(assistantMessagesProvider).value ?? const [];
      final response = await http
          .post(
            config.completionsUri,
            headers: {
              'Content-Type': 'application/json',
              if (config.apiKey.trim().isNotEmpty)
                'Authorization': 'Bearer ${config.apiKey.trim()}',
            },
            body: jsonEncode({
              'model': config.model,
              // The history already ends with the message just stored, so
              // appending it again sent every question twice.
              'messages': [
                // The last ten, with the system message the provider is given
                // alongside them: enough context for a follow-up question
                // without paying for the whole conversation every time.
                for (final message in history.take(10))
                  {'role': message.role, 'content': message.content},
              ],
            }),
          )
          .timeout(const Duration(seconds: 45));

      String reply;
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final body = jsonDecode(utf8.decode(response.bodyBytes));
        final choices = body['choices'] as List?;
        final content = choices == null || choices.isEmpty
            ? null
            : (choices.first['message']?['content'] as String?);
        reply = content?.trim().isNotEmpty == true
            ? content!.trim()
            : '${strings.t(L.assistantError)} (${response.statusCode})';
      } else {
        reply = '${strings.t(L.assistantError)} (${response.statusCode})';
      }
      await repository.addMessage('assistant', reply);
    } catch (error) {
      await repository.addMessage(
        'assistant',
        '${strings.t(L.assistantError)}: $error',
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _openSettings() async {
    final strings = context.strings;
    final config =
        ref.read(assistantConfigProvider).value ?? const AssistantConfig();
    final baseUrl = TextEditingController(text: config.baseUrl);
    final model = TextEditingController(text: config.model);
    final key = TextEditingController(text: config.apiKey);

    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.t(L.assistantConfigure)),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 420),
          child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: baseUrl,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(
                  labelText: strings.t(L.assistantBaseUrl),
                  hintText: 'https://api.example.com/v1',
                ),
              ),
              const SizedBox(height: Space.s),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: () {
                    baseUrl.text = AssistantConfig.geminiBaseUrl;
                    model.text = AssistantConfig.geminiModel;
                  },
                  icon: const Icon(Icons.auto_awesome_outlined, size: 16),
                  label: Text(strings.t(L.assistantGeminiPreset)),
                ),
              ),
              const SizedBox(height: Space.m),
              TextField(
                controller: model,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(
                  labelText: strings.t(L.assistantModel),
                ),
              ),
              const SizedBox(height: Space.m),
              TextField(
                controller: key,
                obscureText: true,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(
                  labelText: strings.t(L.assistantKey),
                ),
              ),
              const SizedBox(height: Space.m),
              Text(
                strings.t(L.assistantKeyNote),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: Space.s),
              Text(
                // Where a key of the user's own comes from, so the screen does
                // not depend on this app ever shipping one.
                strings.t(L.assistantKeySource),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: Space.s),
              Text(
                // Said plainly, because it is the user's own provider account
                // that pays for it: no prices here, they are the provider's to
                // publish and they change.
                strings.t(L.assistantContextNote),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(strings.t(L.cancel)),
          ),
          FilledButton(
            onPressed: () async {
              final candidate = AssistantConfig(
                baseUrl: baseUrl.text,
                model: model.text,
                apiKey: key.text,
              );
              if (candidate.baseUrl.trim().isNotEmpty && !candidate.isSecure) {
                if (context.mounted) {
                  showToast(context, strings.t(L.assistantHttpsOnly));
                }
                return;
              }
              await ref
                  .read(assistantRepositoryProvider)
                  .saveConfig(candidate);
              if (context.mounted) Navigator.of(context).pop();
            },
            child: Text(strings.t(L.save)),
          ),
        ],
      ),
    );
    baseUrl.dispose();
    model.dispose();
    key.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final messages =
        ref.watch(assistantMessagesProvider).value ??
        const <AssistantMessage>[];
    final config = ref.watch(assistantConfigProvider).value;
    final configured = config?.isConfigured ?? false;

    return PageScaffold(
      title: strings.t(L.assistant),
      actions: [
        if (messages.isNotEmpty)
          IconButton(
            tooltip: strings.t(L.assistantClear),
            onPressed: () =>
                ref.read(assistantRepositoryProvider).clearMessages(),
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
        IconButton(
          tooltip: strings.t(L.assistantConfigure),
          onPressed: _openSettings,
          icon: Icon(
            Icons.tune,
            color: configured ? theme.colorScheme.secondary : null,
          ),
        ),
      ],
      child: Column(
        children: [
          if (!configured)
            SectionCard(
              padding: const EdgeInsets.all(Space.m),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 16,
                    color: theme.colorScheme.secondary,
                  ),
                  const SizedBox(width: Space.s),
                  Expanded(
                    child: Text(
                      strings.t(L.assistantPrivacy),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 11.5,
                        height: 1.5,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: Space.m),
          Expanded(
            child: messages.isEmpty
                ? Center(
                    child: Text(
                      // Configured or not, the screen said "not set up" - the
                      // one message that tells a set-up assistant it is broken.
                      configured
                          ? strings.t(L.assistantReady)
                          : strings.t(L.assistantNotConfigured),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.7,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: EdgeInsets.only(
                      bottom: MediaQuery.paddingOf(context).bottom + 24,
                    ),
                    itemCount: messages.length,
                    separatorBuilder: (_, _) => const SizedBox(height: Space.s),
                    itemBuilder: (context, index) {
                      final message = messages[index];
                      final isUser = message.isUser;
                      return Align(
                        alignment: isUser
                            ? AlignmentDirectional.centerEnd
                            : AlignmentDirectional.centerStart,
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 520),
                          padding: const EdgeInsets.all(Space.m),
                          decoration: BoxDecoration(
                            color: isUser
                                ? theme.colorScheme.secondary.withValues(
                                    alpha: 0.16,
                                  )
                                : theme.colorScheme.surfaceContainerLow,
                            borderRadius: Radii.cardBorder,
                          ),
                          child: Text(
                            message.content,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              height: 1.7,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: Space.s),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _input,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: strings.t(L.assistantHint),
                  ),
                ),
              ),
              const SizedBox(width: Space.s),
              FilledButton.icon(
                onPressed: _sending ? null : _send,
                icon: Icon(
                  _sending ? Icons.hourglass_top : Icons.send_outlined,
                  size: 18,
                ),
                label: Text(
                  _sending
                      ? strings.t(L.assistantSending)
                      : strings.t(L.assistantSend),
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.m),
        ],
      ),
    );
  }
}
