import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../app/providers.dart';
import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/tokens.dart';
import '../../domain/models/category.dart';
import '../../domain/models/txn.dart';

Future<void> openTransactionEditor(
  BuildContext context, {
  TxnType initialType = TxnType.expense,
  Txn? existing,
}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          TransactionEditorPage(initialType: initialType, existing: existing),
    ),
  );
}

class TransactionEditorPage extends ConsumerStatefulWidget {
  const TransactionEditorPage({
    super.key,
    this.initialType = TxnType.expense,
    this.existing,
  });

  final TxnType initialType;
  final Txn? existing;

  @override
  ConsumerState<TransactionEditorPage> createState() =>
      _TransactionEditorPageState();
}

class _TransactionEditorPageState extends ConsumerState<TransactionEditorPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _payeeController;
  late final TextEditingController _noteController;

  late TxnType _type;
  late DateTime _date;
  String? _accountId;
  String? _categoryId;
  String? _transferAccountId;
  String? _amountError;
  String? _accountError;
  String? _categoryError;
  String? _transferError;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _type = existing?.type ?? widget.initialType;
    _date = existing?.occurredAt ?? DateTime.now();
    _accountId = existing?.accountId;
    _categoryId = existing?.categoryId;
    _transferAccountId = existing?.transferAccountId;
    _amountController = TextEditingController(
      text: existing == null
          ? ''
          : Money(existing.amountMinor, existing.currency).format(
              withSymbol: false,
            ),
    );
    _payeeController = TextEditingController(text: existing?.payee ?? '');
    _noteController = TextEditingController(text: existing?.note ?? '');
  }

  @override
  void dispose() {
    _amountController.dispose();
    _payeeController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final currency = ref.watch(currencyProvider);
    final accounts = ref.watch(accountsProvider).value ?? const [];
    final categories = ref.watch(categoriesProvider).value ?? const [];

    if (_accountId == null && accounts.isNotEmpty) {
      _accountId = accounts.first.id;
    }

    final categoryKind = _type == TxnType.income
        ? CategoryKind.income
        : CategoryKind.expense;
    final usableCategories = categories
        .where((category) => category.kind == categoryKind)
        .toList();
    if (_categoryId != null &&
        !usableCategories.any((category) => category.id == _categoryId)) {
      _categoryId = null;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existing == null
              ? strings.t('addTransaction')
              : strings.t('editTransaction'),
        ),
        actions: [
          if (widget.existing != null)
            IconButton(
              tooltip: strings.t('delete'),
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(Space.l),
                children: [
                  SegmentedButton<TxnType>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                        value: TxnType.expense,
                        icon: const Icon(Icons.north_east, size: 16),
                        label: Text(strings.t('expense')),
                      ),
                      ButtonSegment(
                        value: TxnType.income,
                        icon: const Icon(Icons.south_west, size: 16),
                        label: Text(strings.t('income')),
                      ),
                      ButtonSegment(
                        value: TxnType.transfer,
                        icon: const Icon(Icons.swap_horiz, size: 16),
                        label: Text(strings.t('transfer')),
                      ),
                    ],
                    selected: {_type},
                    onSelectionChanged: (selection) {
                      setState(() {
                        _type = selection.first;
                        _categoryError = null;
                        _transferError = null;
                      });
                    },
                  ),
                  const SizedBox(height: Space.xl),
                  TextFormField(
                    controller: _amountController,
                    autofocus: widget.existing == null,
                    textDirection: TextDirection.ltr,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                    ),
                    decoration: InputDecoration(
                      labelText: strings.t('amount'),
                      hintText: strings.t('amountHint'),
                      suffixText: currency,
                      prefixIcon: const Icon(Icons.payments_outlined),
                      errorText: _amountError,
                    ),
                  ),
                  const SizedBox(height: Space.l),
                  DropdownButtonFormField<String>(
                    initialValue: _accountId,
                    decoration: InputDecoration(
                      labelText: strings.t('selectAccount'),
                      prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
                      errorText: _accountError,
                    ),
                    items: [
                      for (final account in accounts)
                        DropdownMenuItem(
                          value: account.id,
                          child: Text(account.name),
                        ),
                    ],
                    onChanged: (value) => setState(() => _accountId = value),
                  ),
                  const SizedBox(height: Space.l),
                  if (_type == TxnType.transfer)
                    DropdownButtonFormField<String>(
                      initialValue: _transferAccountId,
                      decoration: InputDecoration(
                        labelText: strings.t('selectTargetAccount'),
                        prefixIcon: const Icon(Icons.arrow_forward_outlined),
                        errorText: _transferError,
                      ),
                      items: [
                        for (final account in accounts)
                          if (account.id != _accountId)
                            DropdownMenuItem(
                              value: account.id,
                              child: Text(account.name),
                            ),
                      ],
                      onChanged: (value) =>
                          setState(() => _transferAccountId = value),
                    )
                  else
                    DropdownButtonFormField<String>(
                      initialValue: _categoryId,
                      decoration: InputDecoration(
                        labelText: strings.t('selectCategory'),
                        prefixIcon: const Icon(Icons.sell_outlined),
                        errorText: _categoryError,
                      ),
                      items: [
                        for (final category in usableCategories)
                          DropdownMenuItem(
                            value: category.id,
                            child: Text(category.name),
                          ),
                      ],
                      onChanged: (value) => setState(() => _categoryId = value),
                    ),
                  const SizedBox(height: Space.l),
                  InkWell(
                    onTap: _pickDate,
                    borderRadius: Radii.cardBorder,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: strings.t('date'),
                        prefixIcon: const Icon(Icons.event_outlined),
                      ),
                      child: Text(
                        Dates.fullDate(_date, strings.locale.languageCode),
                      ),
                    ),
                  ),
                  const SizedBox(height: Space.l),
                  TextFormField(
                    controller: _payeeController,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: '${strings.t('payee')} (${strings.t('optional')})',
                      hintText: strings.t('payeeHint'),
                      prefixIcon: const Icon(Icons.storefront_outlined),
                    ),
                  ),
                  const SizedBox(height: Space.l),
                  TextFormField(
                    controller: _noteController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: '${strings.t('note')} (${strings.t('optional')})',
                      hintText: strings.t('noteHint'),
                      alignLabelWithHint: true,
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
                  const SizedBox(height: Space.l),
                  Text(
                    strings.t('transfersNotCounted'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(DateTime.now().year + 10),
    );
    if (picked != null) {
      setState(() {
        _date = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _date.hour,
          _date.minute,
        );
      });
    }
  }

  Future<void> _save() async {
    final strings = context.strings;
    final currency = ref.read(currencyProvider);
    final parsed = Money.tryParse(_amountController.text, currency);
    var valid = true;
    setState(() {
      _amountError = parsed == null || parsed.minor <= 0
          ? strings.t('invalidAmount')
          : null;
      _accountError = _accountId == null ? strings.t('accountRequired') : null;
      _categoryError = _type != TxnType.transfer && _categoryId == null
          ? strings.t('categoryRequired')
          : null;
      _transferError = _type == TxnType.transfer
          ? (_transferAccountId == null
                ? strings.t('accountRequired')
                : (_transferAccountId == _accountId
                      ? strings.t('sameAccountError')
                      : null))
          : null;
      valid =
          _amountError == null &&
          _accountError == null &&
          _categoryError == null &&
          _transferError == null;
    });
    if (!valid) return;

    final now = DateTime.now();
    final existing = widget.existing;
    final txn = Txn(
      id: existing?.id ?? const Uuid().v4(),
      type: _type,
      amountMinor: parsed!.minor,
      currency: currency,
      occurredAt: _date,
      accountId: _accountId!,
      categoryId: _type == TxnType.transfer ? null : _categoryId,
      transferAccountId: _type == TxnType.transfer ? _transferAccountId : null,
      payee: _payeeController.text.trim().isEmpty
          ? null
          : _payeeController.text.trim(),
      note: _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim(),
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );

    await ref.read(transactionRepositoryProvider).save(txn);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(content: Text(strings.t('transactionSaved'))),
    );
  }

  Future<void> _delete() async {
    final strings = context.strings;
    final existing = widget.existing;
    if (existing == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.t('deleteConfirmTitle')),
        content: Text(strings.t('deleteConfirmBody')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(strings.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(strings.t('delete')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(transactionRepositoryProvider).delete(existing.id);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(SnackBar(content: Text(strings.t('deletedItem'))));
  }
}
