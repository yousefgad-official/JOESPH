import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../app/providers.dart';
import '../../core/format/dates.dart';
import '../../design/app_segmented.dart';
import '../../core/format/numerals.dart';
import '../common/confirm_delete.dart';
import '../../core/format/money.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/screens_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/theme/tokens.dart';
import '../../domain/models/finance_extras.dart';
import '../../domain/models/category.dart';
import '../../domain/models/txn_attachment.dart';
import '../../domain/models/txn.dart';
import '../common/toast.dart';
import 'widgets/split_editor.dart';
import '../common/audit_log.dart';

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
  List<TxnSplit> _splits = const [];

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
          : Money(
              existing.amountMinor,
              existing.currency,
            ).format(withSymbol: false),
    );
    _payeeController = TextEditingController(text: existing?.payee ?? '');
    _noteController = TextEditingController(text: existing?.note ?? '');
    if (existing != null) {
      _loadSplits(existing.id);
    }
  }

  Future<void> _loadSplits(String txnId) async {
    final splits = await ref
        .read(financeExtrasRepositoryProvider)
        .splitsFor(txnId);
    if (!mounted) return;
    setState(() => _splits = splits);
  }

  Future<void> _editSplits(List<Category> categories) async {
    final strings = context.strings;
    final currency = ref.read(currencyProvider);
    final parsed = Money.tryParse(_amountController.text, currency);
    if (parsed == null || parsed.minor <= 0) {
      showToast(context, strings.t('invalidAmount'));
      return;
    }
    final result = await showSplitEditor(
      context,
      txnId: widget.existing?.id ?? 'pending',
      totalMinor: parsed.minor,
      currency: currency,
      categories: categories,
      initial: _splits,
    );
    if (result == null) return;
    if (mounted) setState(() => _splits = result);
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
    // An archived account takes no new movements: offering it would let the
    // user file money into something the app has stopped showing.
    final accounts = (ref.watch(accountsProvider).value ?? const [])
        .where((account) => !account.archived)
        .toList();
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
              child: ListView(
                padding: const EdgeInsets.all(Space.l),
                children: [
                  AppSegmented<TxnType>(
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
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                    decoration: InputDecoration(
                      labelText: strings.t('amount'),
                      hintText: strings.isArabic
                          ? Numerals.latin(strings.t('amountHint'))
                          : strings.t('amountHint'),
                      // The field shows the same symbol every other screen
                      // shows, not the ISO code: EGP250 reads as a code glued
                      // to a number, ج.م 250 reads as money.
                      // A space of its own: the suffix sits flush against
                      // the number, and the rest of the app prints 250 ج.م.
                      suffixText:
                          ' ${Money.currencySymbols[currency] ?? currency}',
                      prefixIcon: const Icon(Icons.payments_outlined),
                      errorText: _amountError,
                    ),
                  ),
                  const SizedBox(height: Space.l),
                  DropdownButtonFormField<String>(
                    initialValue: _accountId,
                    decoration: InputDecoration(
                      labelText: strings.t('selectAccount'),
                      prefixIcon: const Icon(
                        Icons.account_balance_wallet_outlined,
                      ),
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
                      labelText:
                          '${strings.t('payee')} (${strings.t('optional')})',
                      hintText: strings.t('payeeHint'),
                      prefixIcon: const Icon(Icons.storefront_outlined),
                    ),
                  ),
                  const SizedBox(height: Space.l),
                  TextFormField(
                    controller: _noteController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText:
                          '${strings.t('note')} (${strings.t('optional')})',
                      hintText: strings.t('noteHint'),
                      alignLabelWithHint: true,
                    ),
                  ),
                  if (_type != TxnType.transfer) ...[
                    const SizedBox(height: Space.l),
                    OutlinedButton.icon(
                      onPressed: () => _editSplits(usableCategories),
                      icon: const Icon(Icons.call_split, size: 18),
                      label: Text(
                        _splits.isEmpty
                            ? strings.t(L.splitAction)
                            : '${strings.t(L.splitAction)} · ${_splits.length}',
                      ),
                    ),
                  ],
                  const SizedBox(height: Space.l),
                  // A receipt or an invoice on the movement. Only once the
                  // movement exists: a file needs a row to hang on, and the row
                  // is written by the save button below.
                  if (widget.existing != null)
                    _TxnFiles(txnId: widget.existing!.id)
                  else
                    Text(
                      strings.t(L.txnFilesAfterSave),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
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
    if (picked == null || !mounted) return;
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

  /// The log is read by the user, so it gets a word, never the enum's name.
  String _typeKey(TxnType type) => switch (type) {
    TxnType.income => L.income,
    TxnType.expense => L.expense,
    TxnType.transfer => L.transfer,
  };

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

    // One write for the row and its split lines: the old two-step save could
    // leave a transaction whose lines did not match it. A transfer has no
    // lines, so its list is empty and any it had are cleared.
    final splits = [
      if (_type != TxnType.transfer)
        for (final split in _splits)
          TxnSplit(
            id: split.txnId == txn.id ? split.id : const Uuid().v4(),
            txnId: txn.id,
            categoryId: split.categoryId,
            amountMinor: split.amountMinor,
          ),
    ];
    try {
      await ref.read(transactionRepositoryProvider).saveWithSplits(txn, splits);
    } catch (_) {
      // A write that fails (a constraint, a full disk) used to leave the screen
      // exactly as it was, so the user could not tell it had not saved.
      if (!mounted) return;
      showToast(context, strings.t(L.saveFailed));
      return;
    }
    recordAudit(
      ref,
      'txn.save',
      '${strings.t(L.auditTxnSaved)} · ${strings.t(_typeKey(txn.type))}',
    );
    if (!mounted) return;
    Navigator.of(context).pop();
    showToast(context, strings.t('transactionSaved'));
  }

  Future<void> _delete() async {
    final strings = context.strings;
    final existing = widget.existing;
    if (existing == null) return;
    // The same confirm the rest of the app uses, with the amount and the
    // category in the title so the row is recognisable before it is gone.
    final categories = ref.read(categoriesProvider).value ?? const <Category>[];
    Category? category;
    for (final candidate in categories) {
      if (candidate.id == existing.categoryId) {
        category = candidate;
        break;
      }
    }
    final amount = Money(existing.amountMinor, existing.currency).format();
    final shown = strings.isArabic ? Numerals.latin(amount) : amount;
    final what = category == null ? shown : '$shown · ${category.name}';
    if (!await confirmDelete(context, what: what)) return;
    await ref.read(transactionRepositoryProvider).delete(existing.id);
    recordAudit(ref, 'txn.delete', strings.t(L.auditTxnDeleted));
    if (!mounted) return;
    Navigator.of(context).pop();
    showToast(context, strings.t('deletedItem'));
  }
}

/// The files hung on one transaction.
class _TxnFiles extends ConsumerWidget {
  const _TxnFiles({required this.txnId});

  final String txnId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.strings;
    final files =
        ref.watch(txnAttachmentsProvider(txnId)).value ??
        const <TxnAttachment>[];
    return Wrap(
      spacing: Space.s,
      runSpacing: Space.s,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final file in files)
          InputChip(
            avatar: Icon(
              file.isImage
                  ? Icons.image_outlined
                  : Icons.insert_drive_file_outlined,
              size: 15,
            ),
            label: Text(
              file.name.isEmpty ? strings.t(L.txnFiles) : file.name,
              overflow: TextOverflow.ellipsis,
            ),
            onDeleted: () async {
              await ref
                  .read(transactionRepositoryProvider)
                  .removeAttachment(file.id);
              try {
                final onDisk = File(file.path);
                if (onDisk.existsSync()) await onDisk.delete();
              } catch (_) {}
            },
          ),
        ActionChip(
          avatar: const Icon(Icons.attach_file, size: 15),
          label: Text(strings.t(L.addFile)),
          onPressed: () => _add(context, ref),
        ),
      ],
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final strings = context.strings;
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 2400,
        imageQuality: 88,
      );
      if (picked == null) return;
      final directory = await ref.read(documentsDirectoryProvider)();
      final folder = Directory('${directory.path}/receipts');
      if (!folder.existsSync()) folder.createSync(recursive: true);
      final extension = picked.path.split('.').last.toLowerCase();
      final id = const Uuid().v4();
      final target = '${folder.path}/$id.$extension';
      await File(picked.path).copy(target);
      await ref
          .read(transactionRepositoryProvider)
          .addAttachment(
            TxnAttachment(
              id: id,
              txnId: txnId,
              path: target,
              name: picked.name,
              addedAt: DateTime.now(),
            ),
          );
    } catch (_) {
      if (context.mounted) showToast(context, strings.t(S.actionFailed));
    }
  }
}
