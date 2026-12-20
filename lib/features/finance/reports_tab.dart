import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/providers.dart';
import '../../core/export/csv.dart';
import '../../core/export/xlsx.dart';
import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../core/format/numerals.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/l10n/screens_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../domain/models/txn.dart';
import '../common/money_text.dart';
import '../common/section_card.dart';
import '../common/stat_tile.dart';
import 'widgets/category_pie_chart.dart';
import 'widgets/trend_bar_chart.dart';
import '../common/toast.dart';

class ReportsTab extends ConsumerStatefulWidget {
  const ReportsTab({super.key});

  @override
  ConsumerState<ReportsTab> createState() => ReportsTabState();
}

class ReportsTabState extends ConsumerState<ReportsTab> {
  bool _exporting = false;

  Future<void> exportCsv() async {
    if (_exporting) return;
    final strings = context.strings;
    final repository = ref.read(transactionRepositoryProvider);
    final accounts = await ref.read(accountRepositoryProvider).getAccounts();
    final categories = await ref
        .read(categoryRepositoryProvider)
        .getCategories();
    final month = ref.read(monthProvider);

    final txns = await repository.listBetween(
      Dates.startOfMonth(month),
      DateTime(month.year, month.month + 1),
    );

    if (txns.isEmpty) {
      if (!mounted) return;
      showToast(context, strings.t('exportCsvEmpty'));
      return;
    }

    setState(() => _exporting = true);
    try {
      final accountNames = {for (final a in accounts) a.id: a.name};
      final categoryNames = {for (final c in categories) c.id: c.name};
      final buffer = StringBuffer('\uFEFF');
      buffer.writeln(
        [
          L.date,
          L.type,
          L.account,
          L.category,
          L.payee,
          L.amount,
          L.currency,
          L.note,
        ].map((key) => csvCell(strings.t(key))).join(','),
      );
      for (final txn in txns) {
        final typeLabel = switch (txn.type) {
          TxnType.income => strings.t(L.income),
          TxnType.expense => strings.t(L.expense),
          TxnType.transfer => strings.t(L.transfer),
        };
        buffer.writeln(
          [
            txn.occurredAt.toIso8601String().split('T').first,
            typeLabel,
            accountNames[txn.accountId] ?? '',
            categoryNames[txn.categoryId] ?? '',
            txn.payee ?? '',
            Money(txn.amountMinor, txn.currency).amountText,
            txn.currency,
            txn.note ?? '',
          ].map(csvCell).join(','),
        );
      }

      final directory = await getApplicationDocumentsDirectory();
      final fileName = 'joesph-transactions-${Dates.periodKey(month)}.csv';
      final file = File('${directory.path}${Platform.pathSeparator}$fileName');
      await file.writeAsString(buffer.toString(), flush: true);

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'text/csv')],
          subject: fileName,
        ),
      );
      if (!mounted) return;
      showToast(context, '${strings.t('exportCsvDone')} ${file.path}');
    } catch (_) {
      if (mounted) showToast(context, strings.t(S.actionFailed));
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> exportXlsx() async {
    if (_exporting) return;
    final strings = context.strings;
    final repository = ref.read(transactionRepositoryProvider);
    final accounts = await ref.read(accountRepositoryProvider).getAccounts();
    final categories = await ref
        .read(categoryRepositoryProvider)
        .getCategories();
    final month = ref.read(monthProvider);

    final txns = await repository.listBetween(
      Dates.startOfMonth(month),
      DateTime(month.year, month.month + 1),
    );

    if (txns.isEmpty) {
      if (!mounted) return;
      showToast(context, strings.t('exportCsvEmpty'));
      return;
    }

    setState(() => _exporting = true);
    try {
      final accountNames = {for (final a in accounts) a.id: a.name};
      final categoryNames = {for (final c in categories) c.id: c.name};
      final rows = <List<Object?>>[
        for (final txn in txns)
          [
            txn.occurredAt.toIso8601String().split('T').first,
            txn.type.name,
            accountNames[txn.accountId] ?? '',
            categoryNames[txn.categoryId] ?? '',
            txn.payee ?? '',
            Money(txn.amountMinor, txn.currency).amount,
            txn.currency,
            txn.note ?? '',
          ],
      ];
      final bytes = buildXlsx(
        sheetName: Dates.periodKey(month),
        header: const [
          'date',
          'type',
          'account',
          'category',
          'payee',
          'amount',
          'currency',
          'note',
        ],
        rows: rows,
      );

      final directory = await getApplicationDocumentsDirectory();
      final fileName = 'joesph-transactions-${Dates.periodKey(month)}.xlsx';
      final file = File('${directory.path}${Platform.pathSeparator}$fileName');
      await file.writeAsBytes(bytes, flush: true);

      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile(
              file.path,
              mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
            ),
          ],
          subject: fileName,
        ),
      );
      if (!mounted) return;
      showToast(context, '${strings.t('exportCsvDone')} ${file.path}');
    } catch (_) {
      if (mounted) showToast(context, strings.t(S.actionFailed));
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final currency = ref.watch(currencyProvider);
    final totals = ref.watch(monthTotalsProvider);
    final trend = ref.watch(trendProvider).value ?? const <MonthlyTotals>[];
    final spend = ref.watch(categorySpendProvider);
    final locale = strings.locale.languageCode;

    return ListView(
      padding: const EdgeInsets.only(bottom: Space.xl),
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 720
                ? 3
                : (constraints.maxWidth >= 300 ? 2 : 1);
            final width =
                (constraints.maxWidth - (columns - 1) * Space.m) / columns;
            return Wrap(
              spacing: Space.m,
              runSpacing: Space.m,
              children: [
                SizedBox(
                  width: width,
                  child: StatTile(
                    label: strings.t('monthIncome'),
                    icon: Icons.south_west,
                    accent: context.colors.success,
                    value: MoneyText(
                      minor: totals.incomeMinor,
                      currency: currency,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                ),
                SizedBox(
                  width: width,
                  child: StatTile(
                    label: strings.t('monthExpense'),
                    icon: Icons.north_east,
                    accent: context.colors.danger,
                    value: MoneyText(
                      minor: totals.expenseMinor,
                      currency: currency,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                ),
                SizedBox(
                  width: width,
                  child: StatTile(
                    label: strings.t('total'),
                    icon: Icons.savings_outlined,
                    accent: theme.colorScheme.secondary,
                    value: MoneyText(
                      minor: totals.netMinor,
                      currency: currency,
                      signed: true,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: Space.l),
        SectionCard(
          title: strings.t('incomeVsExpense'),
          trailing: Text(
            // "Last 6 months" carries a digit, and this screen was
            // unreachable, so the digit gate never saw it.
            Numerals.of(strings.t('lastSixMonths'), isArabic: strings.isArabic),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          child: TrendBarChart(
            months: trend,
            locale: locale,
            currency: currency,
          ),
        ),
        const SizedBox(height: Space.l),
        SectionCard(
          title: strings.t('categoryBreakdown'),
          child: spend.isEmpty
              ? SizedBox(
                  height: 140,
                  child: EmptyState(
                    icon: Icons.pie_chart_outline,
                    title: strings.t('noDataYet'),
                    body: strings.t('noTransactionsHint'),
                  ),
                )
              : CategoryPieChart(spend: spend, currency: currency),
        ),
        const SizedBox(height: Space.l),
        // The two export methods were written and never called: the screen
        // had no button for them, so a report you cannot take out of the app
        // was the whole feature. Excel first - it is the format the user
        // works in - and CSV underneath for anything that reads a table.
        SectionCard(
          title: strings.t(L.reports),
          child: Column(
            children: [
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _exporting ? null : exportXlsx,
                  icon: const Icon(Icons.table_view_outlined, size: 18),
                  label: Text(strings.t(L.exportXlsx)),
                ),
              ),
              const SizedBox(height: Space.s),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _exporting ? null : exportCsv,
                  icon: const Icon(Icons.description_outlined, size: 18),
                  label: Text(strings.t(L.exportCsv)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.l),
        Text(
          '${strings.t('currency')}: ${Money.zero(currency).format()}',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
