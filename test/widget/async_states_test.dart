import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/app/sections.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/domain/models/document_item.dart';
import 'package:material_ui/material_ui.dart';

/// The three states a screen that reads from the database can be in.
///
/// A list that falls back to "no rows" while the read is running, or after it
/// failed, tells the user their data is gone. These tests hold the read open
/// and fail it, and check the screen says which of the three it is.
void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> pumpApp(
    WidgetTester tester,
    List<Override> overrides, {
    bool settle = true,
  }) async {
    tester.view.physicalSize = const Size(412, 915);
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
          ...overrides,
        ],
        child: const JoesphApp(),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  /// Opens the documents section through the الأدوات sheet. Without settling,
  /// because a pending read keeps the spinner turning and pumpAndSettle would
  /// never return.
  Future<void> openDocuments(WidgetTester tester, {bool settle = true}) async {
    Future<void> advance() async {
      if (settle) {
        await tester.pumpAndSettle();
      } else {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      }
    }

    await tester.tap(find.byIcon(Icons.grid_view_outlined));
    await advance();
    await tester.tap(find.byIcon(AppSection.documents.icon).last);
    await advance();
  }

  testWidgets('a read that has not answered yet shows a spinner', (
    tester,
  ) async {
    // Never completes: the screen has to stay in its loading state.
    final pending = Completer<List<DocumentItem>>();
    addTearDown(() => pending.complete(const <DocumentItem>[]));

    await pumpApp(tester, [
      documentsProvider.overrideWith(
        (ref) => Stream<List<DocumentItem>>.fromFuture(pending.future),
      ),
    ], settle: false);
    await openDocuments(tester, settle: false);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    // The empty library message must not stand in for a read that is running.
    expect(find.text('لا مستندات بعد'), findsNothing);
  });

  testWidgets('a failed read says so in Arabic and offers the retry', (
    tester,
  ) async {
    await pumpApp(tester, [
      documentsProvider.overrideWith(
        (ref) => Stream<List<DocumentItem>>.error(StateError('read failed')),
      ),
    ]);
    await openDocuments(tester);

    expect(find.text('تعذر قراءة البيانات'), findsOneWidget);
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    // Reading again is offered, and taking it does not throw.
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('تعذر قراءة البيانات'), findsOneWidget);
  });
}
