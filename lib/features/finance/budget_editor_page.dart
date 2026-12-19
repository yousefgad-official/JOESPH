import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../app/providers.dart';
import '../../core/format/money.dart';
import '../../core/format/dates.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/tokens.dart';
import '../../domain/models/budget.dart';
import '../../domain/models/category.dart';
import '../common/toast.dart';

Future<void> openBudgetEditor(BuildContext context, {Budget? existing}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => BudgetEditorPage(existing: existing)),
  );
}

class BudgetEditorPage extends ConsumerStatefulWidget {
  const BudgetEditorPage({super.key, this.existing});

  final Budget? existing;

  @override
  ConsumerState<BudgetEditorPage> createState() => _BudgetEditorPageState();
}

class _BudgetEditorPageState extends ConsumerState<BudgetEditorPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _limitController;
  String? _categoryId;
  String? _limitError;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _categoryId = existing?.categoryId;
    _limitController = TextEditingController(
      text: existing == null
          ? ''
          : Money(existing.limitMinor, existing.currency).format(
              withSymbol: false,
            ),
    );
  }

  @override
  void dispose() {
    _limitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final currency = ref.watch(currencyProvider);
    final periodKey = ref.watch(currentPeriodKeyProvider);
    final categories =
        ref
            .watch(categoriesProvider)
            .value
            ?.where((category) => category.kind == CategoryKind.expense)
            .toList() ??
        const [];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existing == null
              ? strings.t('addBudget')
              : strings.t('editBudget'),
        ),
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
                  DropdownButtonFormField<String?>(
                    initialValue: _categoryId,
                    decoration: InputDecoration(
                      labelText: strings.t('category'),
                      prefixIcon: const Icon(Icons.sell_outlined),
                    ),
                    items: [
                      DropdownMenuItem<String?>(
                        value: null,
                        child: Text(strings.t('budgetOverall')),
                      ),
                      for (final category in categories)
                        DropdownMenuItem<String?>(
                          value: category.id,
                          child: Text(category.name),
                        ),
                    ],
                    onChanged: (value) => setState(() => _categoryId = value),
                  ),
                  const SizedBox(height: Space.l),
                  TextFormField(
                    controller: _limitController,
                    textDirection: TextDirection.ltr,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: strings.t('budgetLimit'),
                      // The period as the user reads it, and the currency as
                      // a symbol: "EGP • 2026-12" is a key and a date, not a
                      // label.
                      helperText:
                          '${Dates.monthYear(Dates.parsePeriodKey(periodKey) ?? DateTime.now(), strings.locale.languageCode)}'
                          ' • ${Money(0, currency).symbolFor(strings.locale.languageCode)}',
                      prefixIcon: const Icon(Icons.track_changes_outlined),
                      errorText: _limitError,
                    ),
                  ),
                  const SizedBox(height: Space.l),
                  Text(
                    strings.t('alertAt'),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: Space.s),
                  const Wrap(
                    spacing: Space.s,
                    children: [
                      Chip(label: Text('50%')),
                      Chip(label: Text('75%')),
                      Chip(label: Text('90%')),
                      Chip(label: Text('100%')),
                    ],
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

  Future<void> _save() async {
    final strings = context.strings;
    if (!_formKey.currentState!.validate()) return;
    final currency = ref.read(currencyProvider);
    final parsed = Money.tryParse(_limitController.text, currency);
    if (parsed == null || parsed.minor <= 0) {
      setState(() => _limitError = strings.t('invalidAmount'));
      return;
    }

    final now = DateTime.now();
    final existing = widget.existing;
    final budget = Budget(
      id: existing?.id ?? const Uuid().v4(),
      periodKey: existing?.periodKey ?? ref.read(currentPeriodKeyProvider),
      categoryId: _categoryId,
      limitMinor: parsed.minor,
      currency: currency,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    await ref.read(budgetRepositoryProvider).save(budget);
    if (!mounted) return;
    Navigator.of(context).pop();
    showToast(context, strings.t('budgetSaved'));
  }
}
