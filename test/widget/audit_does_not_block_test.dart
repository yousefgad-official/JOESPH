import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/sections.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/domain/repositories/audit_repository.dart';
import 'package:material_ui/material_ui.dart';

/// An audit trail that never answers, the way a disk under pressure does not.
class _StuckAudit implements AuditRepository {
  final Completer<void> _never = Completer<void>();

  @override
  Future<void> record(String kind, String detail) => _never.future;

  @override
  Stream<List<AuditEntry>> watchRecent({int limit = 100}) => const Stream.empty();

  @override
  Future<int> count() async => 0;

  @override
  Future<void> clear() async {}
}

/// The audit line records what happened; it does not make it happen. Awaiting
/// it before closing the screen or showing the confirmation leaves the user
/// with a saved row and no sign of it - and a second tap saves it again.
class _FixedSection extends AppSectionNotifier {
  _FixedSection(this.section);
  final AppSection section;
  @override
  AppSection build() => section;
}

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
  });

  tearDown(() async => db.close());

  testWidgets('setting the lock confirms even when the audit write never lands', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          splashDurationProvider.overrideWithValue(Duration.zero),
          // The shell opens on settings: the home bar no longer carries a gear.
          appSectionProvider.overrideWith(() => _FixedSection(AppSection.settings)),
          auditRepositoryProvider.overrideWithValue(_StuckAudit()),
        ],
        child: const JoesphApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.pumpAndSettle();

    // The lock section sits far down the settings page, so the page has to be
    // scrolled to it before the row exists in the tree.
    // The page builds its rows lazily, so the section has to be scrolled to
    // the way a thumb reaches it: the row is not in the tree until it is.
    final setPin = find.text('ضع رمز قفل', skipOffstage: false);
    // A drag from inside the page, not from a finder: the shell has a sidebar
    // of its own, and the last scrollable in the tree is not the page's.
    for (var i = 0; i < 25 && setPin.evaluate().isEmpty; i++) {
      await tester.dragFrom(const Offset(720, 800), const Offset(0, -400));
      await tester.pumpAndSettle();
    }
    expect(setPin, findsWidgets, reason: 'the lock section is not on the page');
    await tester.ensureVisible(setPin.first);
    await tester.pumpAndSettle();
    await tester.tap(setPin.first);
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '1234');
    await tester.enterText(fields.at(1), '1234');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'حفظ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(
      find.text('القفل اتفعّل'),
      findsOneWidget,
      reason: 'the lock is set; the audit line hanging must not hide that',
    );
  });
}
