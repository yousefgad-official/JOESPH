import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../app/providers.dart';
import '../../core/format/numerals.dart';
import '../../core/l10n/keys.dart';
import '../../domain/repositories/account_repository.dart';
import '../../core/format/money.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/tokens.dart';
import '../../domain/models/account.dart';
import '../common/confirm_delete.dart';
import '../common/toast.dart';

Future<void> openAccountEditor(BuildContext context, {Account? existing}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => AccountEditorPage(existing: existing),
    ),
  );
}

class AccountEditorPage extends ConsumerStatefulWidget {
  const AccountEditorPage({super.key, this.existing});

  final Account? existing;

  @override
  ConsumerState<AccountEditorPage> createState() => _AccountEditorPageState();
}

class _AccountEditorPageState extends ConsumerState<AccountEditorPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _balanceController;
  late AccountType _type;
  String? _balanceError;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _balanceController = TextEditingController(
      text: existing == null
          ? ''
          : Money(
              existing.openingBalanceMinor,
              existing.currency,
            ).format(withSymbol: false),
    );
    _type = existing?.type ?? AccountType.cash;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final currency = ref.watch(currencyProvider);

    final existing = widget.existing;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          existing == null ? strings.t('addAccount') : strings.t('editAccount'),
        ),
        actions: [
          if (existing != null) ...[
            // The account screen could create an account and never remove
            // one: the only delete lived in a tab nothing reached. Archive
            // first, because the refusal message already tells the user to.
            IconButton(
              tooltip: existing.archived
                  ? strings.t(L.restore)
                  : strings.t(L.archive),
              onPressed: () => _toggleArchived(existing),
              icon: Icon(
                existing.archived
                    ? Icons.unarchive_outlined
                    : Icons.archive_outlined,
              ),
            ),
            IconButton(
              tooltip: strings.t(L.delete),
              onPressed: () => _delete(existing),
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(Space.l),
                children: [
                  TextFormField(
                    controller: _nameController,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: strings.t('accountName'),
                      prefixIcon: const Icon(Icons.badge_outlined),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return strings.t('required');
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: Space.l),
                  DropdownButtonFormField<AccountType>(
                    initialValue: _type,
                    decoration: InputDecoration(
                      labelText: strings.t('accountType'),
                      prefixIcon: const Icon(Icons.account_balance_outlined),
                    ),
                    items: [
                      for (final type in AccountType.values)
                        DropdownMenuItem(
                          value: type,
                          child: Text(_typeLabel(strings, type)),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _type = value);
                    },
                  ),
                  const SizedBox(height: Space.l),
                  TextFormField(
                    controller: _balanceController,
                    textDirection: TextDirection.ltr,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: InputDecoration(
                      labelText: strings.t('openingBalance'),
                      // The code "EGP" is a key, not a label: the screen
                      // shows the currency the way the amounts do.
                      helperText: Money(
                        0,
                        currency,
                      ).symbolFor(strings.locale.languageCode),
                      prefixIcon: const Icon(Icons.payments_outlined),
                      errorText: _balanceError,
                    ),
                  ),
                  const SizedBox(height: Space.xl),
                  FilledButton(
                    onPressed: _save,
                    child: Text(strings.t('save')),
                  ),
                  const SizedBox(height: Space.s),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(strings.t('cancel')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _toggleArchived(Account account) async {
    final strings = context.strings;
    await ref
        .read(accountRepositoryProvider)
        .setArchived(account.id, archived: !account.archived);
    if (!mounted) return;
    Navigator.of(context).pop();
    showToast(context, strings.t(account.archived ? L.restore : L.archived));
  }

  Future<void> _delete(Account account) async {
    final strings = context.strings;
    if (!await confirmDelete(context, what: account.name)) return;
    if (!mounted) return;
    try {
      await ref.read(accountRepositoryProvider).delete(account.id);
    } on AccountInUseException catch (error) {
      if (!mounted) return;
      // A raw database error is what the caller got before this message
      // existed, and it is the reason the delete never shipped: it has to
      // travel with the button.
      final ar = strings.isArabic;
      final reasons = <String>[
        if (error.hasMovements)
          '${strings.t(L.accountHasMovements)} '
              '(${Numerals.count(error.movementCount, isArabic: ar)})',
        if (error.hasRecurringRules)
          '${strings.t(L.accountHasRules)} '
              '(${Numerals.count(error.recurringRuleCount, isArabic: ar)})',
      ];
      showToast(
        context,
        '${reasons.join(' ')}'
        '\n'
        '${strings.t(L.accountArchiveHint)}',
      );
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pop();
    showToast(context, strings.t(L.deletedItem));
  }

  String _typeLabel(AppStrings strings, AccountType type) => switch (type) {
    AccountType.cash => strings.t('cash'),
    AccountType.bank => strings.t('bank'),
    AccountType.wallet => strings.t('wallet'),
    AccountType.savings => strings.t('savings'),
    AccountType.credit => strings.t('credit'),
  };

  Future<void> _save() async {
    final strings = context.strings;
    if (!_formKey.currentState!.validate()) return;

    final currency = ref.read(currencyProvider);
    final raw = _balanceController.text.trim();
    var openingMinor = 0;
    if (raw.isNotEmpty) {
      final parsed = Money.tryParse(raw, currency);
      if (parsed == null) {
        setState(() => _balanceError = strings.t('invalidBalance'));
        return;
      }
      openingMinor = parsed.minor;
    }

    final now = DateTime.now();
    final existing = widget.existing;
    final account = Account(
      id: existing?.id ?? const Uuid().v4(),
      name: _nameController.text.trim(),
      type: _type,
      openingBalanceMinor: openingMinor,
      currency: currency,
      archived: existing?.archived ?? false,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );

    await ref.read(accountRepositoryProvider).save(account);
    if (!mounted) return;
    Navigator.of(context).pop();
    showToast(context, strings.t('accountSaved'));
  }
}
