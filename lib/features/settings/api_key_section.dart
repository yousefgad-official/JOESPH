import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/assistant/assistant_stream.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/l10n/screens_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';
import '../../domain/models/assistant.dart';
import '../common/section_card.dart';

/// How a stored key is shown back to the user: never the whole thing.
///
/// A key on screen is a key in a screenshot and in a shoulder-surfer's phone.
/// The last four characters are enough to tell two keys apart.
String maskApiKey(String key) {
  final trimmed = key.trim();
  if (trimmed.isEmpty) return '';
  if (trimmed.length <= 8) return '••••••••';
  return '••••••••${trimmed.substring(trimmed.length - 4)}';
}

/// The provider, the model and the user's own key, in one place.
///
/// JOESPH ships no key and pays for no API. The key the user pastes here goes
/// into the platform keystore, never into the database, the backup or the
/// build; every request reads it from there through one provider. Empty means
/// the assistant stays off, which is the shipped default.
///
/// The provider and the model are chosen here too, because a key alone is not
/// enough: the screen used to ask for a base URL and a model name in the
/// assistant itself, and a retired model name answered 404 with nothing on
/// screen to say which of the two was wrong.
class ApiKeySection extends ConsumerStatefulWidget {
  const ApiKeySection({super.key});

  @override
  ConsumerState<ApiKeySection> createState() => _ApiKeySectionState();
}

class _ApiKeySectionState extends ConsumerState<ApiKeySection> {
  bool _testing = false;
  String? _result;
  bool _resultOk = false;

  AssistantConfig get _config =>
      ref.watch(assistantConfigProvider).value ?? const AssistantConfig();

  Future<void> _save(AssistantConfig config) =>
      ref.read(assistantRepositoryProvider).saveConfig(config);

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final config = _config;
    final hasKey = config.apiKey.trim().isNotEmpty;
    final theme = Theme.of(context);
    final quiet = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return SectionCard(
      title: strings.t(S.setApiKey),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            hasKey ? maskApiKey(config.apiKey) : strings.t(S.apiKeyNone),
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: Space.xs),
          Text(
            hasKey
                ? strings.t(S.apiKeyStoredBody)
                : strings.t(S.apiKeyNoneBody),
            style: quiet,
          ),
          const SizedBox(height: Space.m),
          Row(
            children: <Widget>[
              FilledButton.tonalIcon(
                onPressed: () => _editKey(config),
                icon: const Icon(Icons.key_outlined, size: 18),
                label: Text(
                  hasKey ? strings.t(S.apiKeyChange) : strings.t(S.apiKeySet),
                ),
              ),
              if (hasKey) ...<Widget>[
                const SizedBox(width: Space.s),
                TextButton.icon(
                  onPressed: () => _clear(config),
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: Text(strings.t(S.apiKeyClear)),
                ),
              ],
            ],
          ),
          const SizedBox(height: Space.l),
          Text(
            strings.t(L.assistantProvider),
            style: theme.textTheme.labelLarge,
          ),
          const SizedBox(height: Space.xs),
          Wrap(
            spacing: Space.s,
            runSpacing: Space.xs,
            children: <Widget>[
              ChoiceChip(
                label: Text(strings.t(L.assistantProviderGemini)),
                selected: config.isGemini,
                onSelected: (_) {
                  // Switching provider moves the endpoint with it: a Gemini
                  // model name on someone else's endpoint, or the reverse, is
                  // the 404 this section exists to prevent.
                  _save(
                    config.copyWith(
                      baseUrl: AssistantConfig.geminiBaseUrl,
                      model: AssistantConfig.geminiModel,
                    ),
                  );
                  setState(() => _result = null);
                },
              ),
              ChoiceChip(
                label: Text(strings.t(L.assistantProviderCustom)),
                selected: !config.isGemini,
                onSelected: (_) {
                  _save(config.copyWith(baseUrl: '', model: ''));
                  setState(() => _result = null);
                },
              ),
            ],
          ),
          const SizedBox(height: Space.m),
          Text(strings.t(L.assistantModel), style: theme.textTheme.labelLarge),
          const SizedBox(height: Space.xs),
          if (config.isGemini)
            Wrap(
              spacing: Space.s,
              runSpacing: Space.xs,
              children: <Widget>[
                for (final model in AssistantConfig.geminiModels)
                  ChoiceChip(
                    label: Text(model),
                    selected:
                        config.model.trim() == model ||
                        (config.model.trim().isEmpty &&
                            model == AssistantConfig.geminiModel),
                    onSelected: (_) {
                      _save(config.copyWith(model: model));
                      setState(() => _result = null);
                    },
                  ),
              ],
            )
          else
            TextFormField(
              initialValue: config.model,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                isDense: true,
                hintText: strings.t(L.assistantModelHint),
              ),
              onChanged: (value) => _save(config.copyWith(model: value.trim())),
            ),
          if (!config.isGemini) ...[
            const SizedBox(height: Space.m),
            Text(
              strings.t(L.assistantBaseUrl),
              style: theme.textTheme.labelLarge,
            ),
            const SizedBox(height: Space.xs),
            TextFormField(
              initialValue: config.baseUrl,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                isDense: true,
                hintText: 'https://api.example.com/v1',
              ),
              onChanged: (value) =>
                  _save(config.copyWith(baseUrl: value.trim())),
            ),
          ],
          const SizedBox(height: Space.m),
          Row(
            children: <Widget>[
              OutlinedButton.icon(
                onPressed: hasKey && !_testing ? () => _test(config) : null,
                icon: _testing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.bolt_outlined, size: 18),
                label: Text(strings.t(L.assistantTest)),
              ),
              const SizedBox(width: Space.s),
              Flexible(
                child: Text(
                  hasKey
                      ? strings.t(L.assistantTestHint)
                      : strings.t(L.assistantTestNoKey),
                  style: quiet,
                ),
              ),
            ],
          ),
          if (_result != null) ...[
            const SizedBox(height: Space.s),
            Text(
              _result!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: _resultOk
                    ? context.colors.success
                    : context.colors.danger,
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// One short question, asked for real. It is the only way to tell a wrong
  /// model name (404) from a refused key (401) before the user types into the
  /// assistant and gets a sentence that fits neither.
  Future<void> _test(AssistantConfig config) async {
    final strings = context.strings;
    setState(() {
      _testing = true;
      _result = null;
    });
    final client = http.Client();
    String? failure;
    var ok = false;
    try {
      await for (final chunk in streamAssistantReply(
        client: client,
        config: config,
        history: const <AssistantMessage>[],
        question: strings.t(L.assistantTestQuestion),
      )) {
        if (chunk.failure != null) {
          failure = switch (chunk.failure!) {
            AssistantFailure.noKey => strings.t(L.assistantTestNoKey),
            AssistantFailure.badKey => strings.t(L.assistantBadKey),
            AssistantFailure.rateLimited => strings.t(L.assistantRateLimited),
            AssistantFailure.disconnected => strings.t(L.assistantOffline),
            AssistantFailure.provider => strings.t(L.assistantTestProvider),
          };
          break;
        }
        ok = true;
        break;
      }
    } finally {
      client.close();
    }
    if (!mounted) return;
    setState(() {
      _testing = false;
      _resultOk = ok;
      _result = ok
          ? strings.t(L.assistantTestOk)
          : (failure ?? strings.t(L.assistantTestProvider));
    });
  }

  Future<void> _editKey(AssistantConfig config) async {
    final entered = await showDialog<String>(
      context: context,
      builder: (_) => const _ApiKeyDialog(),
    );
    if (entered == null) return;
    await _save(config.copyWith(apiKey: entered));
    if (mounted) setState(() => _result = null);
  }

  Future<void> _clear(AssistantConfig config) async {
    final strings = context.strings;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.t(S.apiKeyClearTitle)),
        content: Text(strings.t(S.apiKeyClearBody)),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(strings.t(L.cancel)),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(strings.t(S.apiKeyClear)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _save(config.copyWith(apiKey: ''));
    if (mounted) setState(() => _result = null);
  }
}

class _ApiKeyDialog extends StatefulWidget {
  const _ApiKeyDialog();

  @override
  State<_ApiKeyDialog> createState() => _ApiKeyDialogState();
}

class _ApiKeyDialogState extends State<_ApiKeyDialog> {
  final TextEditingController _key = TextEditingController();

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    return AlertDialog(
      title: Text(s.t(S.setApiKey)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          TextField(
            controller: _key,
            autofocus: true,
            obscureText: true,
            enableSuggestions: false,
            autocorrect: false,
            decoration: InputDecoration(
              labelText: s.t(S.apiKeyField),
              hintText: 'AIza…',
            ),
          ),
          const SizedBox(height: Space.s),
          Text(
            s.t(S.apiKeyPrivacy),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.t(L.cancel)),
        ),
        FilledButton(
          onPressed: () {
            final value = _key.text.trim();
            if (value.isEmpty) return;
            Navigator.of(context).pop(value);
          },
          child: Text(s.t(L.save)),
        ),
      ],
    );
  }
}
