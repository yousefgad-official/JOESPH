import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../core/format/money.dart';
import '../../../core/format/numerals.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/l10n/keys.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/models/category.dart';
import '../../../domain/models/finance_extras.dart';

/// Splits one transaction across several categories.
///
/// The parts have to add up to the transaction total exactly; the dialog shows
/// what is still unassigned so the user never has to do the arithmetic.
Future<List<TxnSplit>?> showSplitEditor(
  BuildContext context, {
  required String txnId,
  required int totalMinor,
  required String currency,
  required List<Category> categories,
  required List<TxnSplit> initial,
}) {
  return showDialog<List<TxnSplit>>(
    context: context,
    builder: (context) => _SplitDialog(
      txnId: txnId,
      totalMinor: totalMinor,
      currency: currency,
      categories: categories,
      initial: initial,
    ),
  );
}

class _Row {
  _Row({required this.categoryId, required this.controller});

  String? categoryId;
  final TextEditingController controller;
}

class _SplitDialog extends StatefulWidget {
  const _SplitDialog({
    required this.txnId,
    required this.totalMinor,
    required this.currency,
    required this.categories,
    required this.initial,
  });

  final String txnId;
  final int totalMinor;
  final String currency;
  final List<Category> categories;
  final List<TxnSplit> initial;

  @override
  State<_SplitDialog> createState() => _SplitDialogState();
}

class _SplitDialogState extends State<_SplitDialog> {
  /// Amounts read in the screen's own digits: the digit guard found a Latin
  /// "1,250.50" in the remaining line of an Arabic dialog.
  String _amount(int minor) => Numerals.of(
    Money(minor, widget.currency).format(),
    isArabic: context.strings.isArabic,
  );

  late final List<_Row> _rows = [
    for (final split in widget.initial)
      _Row(
        categoryId: split.categoryId,
        controller: TextEditingController(
          text: Money(split.amountMinor, widget.currency).format(
            withSymbol: false,
          ),
        ),
      ),
  ];

  String? _error;

  @override
  void dispose() {
    for (final row in _rows) {
      row.controller.dispose();
    }
    super.dispose();
  }

  int get _assignedMinor => _rows.fold<int>(
    0,
    (sum, row) =>
        sum + (Money.tryParse(row.controller.text, widget.currency)?.minor ?? 0),
  );

  void _addRow() {
    setState(() {
      _rows.add(_Row(categoryId: null, controller: TextEditingController()));
    });
  }

  void _removeRow(int index) {
    setState(() {
      _rows.removeAt(index).controller.dispose();
      _error = null;
    });
  }

  void _submit() {
    final strings = context.strings;
    if (_rows.isEmpty) {
      Navigator.of(context).pop(<TxnSplit>[]);
      return;
    }
    final splits = <TxnSplit>[];
    for (final row in _rows) {
      final minor = Money.tryParse(row.controller.text, widget.currency)?.minor;
      if (row.categoryId == null || minor == null || minor <= 0) {
        setState(() => _error = strings.t(L.required));
        return;
      }
      splits.add(
        TxnSplit(
          id: const Uuid().v4(),
          txnId: widget.txnId,
          categoryId: row.categoryId!,
          amountMinor: minor,
        ),
      );
    }
    if (_assignedMinor != widget.totalMinor) {
      setState(
        () => _error =
            '${strings.t(L.splitRemaining)}: '
            '${_amount(widget.totalMinor - _assignedMinor)}',
      );
      return;
    }
    Navigator.of(context).pop(splits);
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final remaining = widget.totalMinor - _assignedMinor;

    return AlertDialog(
      title: Text(strings.t(L.splitAcross)),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${strings.t(L.splitRemaining)}: '
                '${_amount(remaining)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: remaining == 0
                      ? theme.colorScheme.secondary
                      : theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: Space.m),
              for (var i = 0; i < _rows.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.s),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: DropdownButtonFormField<String>(
                          initialValue: _rows[i].categoryId,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: strings.t(L.category),
                          ),
                          items: [
                            for (final category in widget.categories)
                              DropdownMenuItem(
                                value: category.id,
                                child: Text(
                                  category.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (value) =>
                              setState(() => _rows[i].categoryId = value),
                        ),
                      ),
                      const SizedBox(width: Space.s),
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: _rows[i].controller,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: strings.t(L.amount),
                          ),
                          onChanged: (_) => setState(() => _error = null),
                        ),
                      ),
                      IconButton(
                        tooltip: context.strings.t(L.delete),
                        onPressed: () => _removeRow(i),
                        icon: const Icon(Icons.close, size: 18),
                      ),
                    ],
                  ),
                ),
              if (_error != null) ...[
                const SizedBox(height: Space.s),
                Text(
                  _error!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: _addRow,
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(strings.t(L.addPart)),
                ),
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
          onPressed: _submit,
          child: Text(strings.t(L.save)),
        ),
      ],
    );
  }
}
