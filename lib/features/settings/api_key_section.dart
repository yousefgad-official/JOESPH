import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/l10n/screens_strings.dart';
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

/// The user's own API key, in one place.
///
/// JOESPH ships no key and pays for no API. The key the user pastes here goes
/// into the platform keystore, never into the database, the backup or the
/// build; every request reads it from there through one provider. Empty means
/// the assistant stays off, which is the shipped default.
class ApiKeySection extends ConsumerWidget {
  const ApiKeySection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = context.strings;
    final AssistantConfig config =
        ref.watch(assistantConfigProvider).value ?? const AssistantConfig();
    final bool hasKey = config.apiKey.trim().isNotEmpty;
    // A key the build carried is a default, not a lock: the section says which
    // one is in use and always leaves the user's own key one tap away.
    final bool hasBuiltIn = AssistantConfig.builtInKey.trim().isNotEmpty;
    final bool builtInInUse = !hasKey && hasBuiltIn;

    return SectionCard(
      title: s.t(S.setApiKey),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            hasKey
                ? maskApiKey(config.apiKey)
                : builtInInUse
                ? s.t(S.apiKeyBuiltIn)
                : s.t(S.apiKeyNone),
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: Space.xs),
          Text(
            hasKey
                ? s.t(S.apiKeyStoredBody)
                : builtInInUse
                ? s.t(S.apiKeyBuiltInBody)
                : s.t(S.apiKeyNoneBody),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: Space.m),
          Row(
            children: <Widget>[
              FilledButton.tonalIcon(
                onPressed: () => _edit(context, ref, config),
                icon: const Icon(Icons.key_outlined, size: 18),
                label: Text(hasKey ? s.t(S.apiKeyChange) : s.t(S.apiKeySet)),
              ),
              if (hasKey) ...<Widget>[
                const SizedBox(width: Space.s),
                TextButton.icon(
                  onPressed: () => _clear(context, ref, config),
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: Text(s.t(S.apiKeyClear)),
                ),
              ],
            ],
          ),
          if (hasKey && hasBuiltIn) ...[
            const SizedBox(height: Space.xs),
            Text(
              s.t(S.apiKeyOwnWins),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          if (hasKey && hasBuiltIn)
            Text(
              s.t(S.apiKeyClearToBuiltIn),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    AssistantConfig config,
  ) async {
    final String? entered = await showDialog<String>(
      context: context,
      builder: (BuildContext ctx) => const _ApiKeyDialog(),
    );
    if (entered == null) {
      return;
    }
    await ref
        .read(assistantRepositoryProvider)
        .saveConfig(
          AssistantConfig(
            baseUrl: config.baseUrl,
            model: config.model,
            apiKey: entered,
          ),
        );
  }

  Future<void> _clear(
    BuildContext context,
    WidgetRef ref,
    AssistantConfig config,
  ) async {
    final AppStrings s = context.strings;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(s.t(S.apiKeyClearTitle)),
        content: Text(s.t(S.apiKeyClearBody)),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.t(L.cancel)),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.t(S.apiKeyClear)),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    await ref
        .read(assistantRepositoryProvider)
        .saveConfig(
          AssistantConfig(baseUrl: config.baseUrl, model: config.model),
        );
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
    final AppStrings s = context.strings;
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
            final String value = _key.text.trim();
            if (value.isEmpty) {
              return;
            }
            Navigator.of(context).pop(value);
          },
          child: Text(s.t(L.save)),
        ),
      ],
    );
  }
}
