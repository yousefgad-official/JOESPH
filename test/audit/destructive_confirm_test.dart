import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/design/design.dart';
import 'package:joesph/core/theme/app_theme.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_audit_repository.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/features/settings/audit_section.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations, GlobalCupertinoLocalizations;

void main() {
  late AppDatabase db;
  late DriftAuditRepository audit;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
    audit = DriftAuditRepository(db);
  });

  tearDown(() async => db.close());

  Future<void> pumpSection(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 5));
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('ar'),
          supportedLocales: AppStrings.supportedLocales,
          localizationsDelegates: const [
            AppStrings.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: const Scaffold(body: AuditSection()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  // The log used to be cleared by one tap on a text button, with no question
  // and no way back. This is the guard that would have caught it.
  testWidgets('clearing the log asks first and says how much goes', (
    tester,
  ) async {
    for (var i = 0; i < 3; i++) {
      await audit.record('txn.save', 'معاملة $i');
    }
    await pumpSection(tester);

    await tester.tap(find.text('امسح السجل'));
    await tester.pumpAndSettle();

    expect(find.text('مسح سجل التغييرات؟'), findsOneWidget);
    expect(find.textContaining('٣ تغيير'), findsOneWidget);
    // Nothing has gone yet: the question is still on the screen.
    expect(await audit.count(), 3);

    // Cancelling keeps the log exactly as it was.
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();
    expect(await audit.count(), 3);

    // Confirming is the only path that clears it.
    await tester.tap(find.text('امسح السجل'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(AppButton, 'امسح السجل'));
    // The confirmation toast owns a timer of its own; pumping it out keeps the
    // test from ending on a pending one.
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));
    expect(await audit.count(), 0);
  });

  testWidgets('the dialog clears in the danger colour, not the brand', (
    tester,
  ) async {
    await audit.record('txn.save', 'معاملة');
    await pumpSection(tester);
    await tester.tap(find.text('امسح السجل'));
    await tester.pumpAndSettle();

    // The system's dialog draws the confirm in the danger colour through its
    // danger variant, never in the brand colour.
    final button = tester.widget<AppButton>(
      find.widgetWithText(AppButton, 'امسح السجل'),
    );
    expect(button.variant, AppButtonVariant.danger);
    expect(AppButtonVariant.danger, isNot(AppButtonVariant.primary));
  });

  // Every place that can empty or delete data goes through the one confirm.
  // A raw AlertDialog with its own FilledButton draws the brand colour and
  // asks nothing that names what is going.
  test('no destructive flow builds its own dialog', () {
    const guarded = {
      'lib/features/settings/audit_section.dart': 'showAppConfirm(',
      'lib/features/settings/settings_page.dart': 'showAppConfirm(',
      'lib/features/finance/transactions_tab.dart': 'confirmDelete(',
      'lib/features/finance/transaction_editor_page.dart': 'confirmDelete(',
      'lib/features/finance/accounts_tab.dart': 'confirmDelete(',
    };
    for (final entry in guarded.entries) {
      final source = File(entry.key).readAsStringSync();
      expect(
        source.contains(entry.value),
        isTrue,
        reason: '${entry.key} must ask through ${entry.value}',
      );
      expect(
        source.contains("title: Text(strings.t('deleteConfirmTitle'))") ||
            source.contains("title: Text(strings.t('deleteAllData'))"),
        isFalse,
        reason: '${entry.key} still builds its own delete dialog',
      );
    }
  });

  // A store emptied in one call without a question in the same file is the
  // shape of the bug this file was written for.
  test('a store is never cleared without a confirm beside it', () {
    final offenders = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      if (entity.path.contains('/db/') ||
          entity.path.contains('/repositories/')) {
        continue;
      }
      final source = entity.readAsStringSync();
      if (!source.contains('Provider).clear()')) continue;
      final guarded =
          source.contains('showAppConfirm(') || source.contains('confirmDelete(');
      if (!guarded) offenders.add(entity.path);
    }
    expect(offenders, isEmpty, reason: 'unguarded clears: $offenders');
  });
}
