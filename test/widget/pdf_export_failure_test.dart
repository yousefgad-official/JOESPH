import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:material_ui/material_ui.dart';

/// NOTE for whoever writes the next widget test here: a page built on its own
/// inside a bare MaterialApp throws while building its text fields (seen with
/// the assistant's message box). Open screens through the real shell, the way
/// every passing widget test in this folder does, and scroll the target into
/// the tree before tapping it.
///
/// Exporting the monthly summary has to fail loudly: the button used to throw
/// into nothing and leave the screen exactly as it was. The documents folder is
/// not available in a test, so this is the failure path.
void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
  });

  tearDown(() async => db.close());

  testWidgets('a failed PDF export says so', (tester) async {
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
          // No documents folder: the export has to fail the way it does on a
          // device that has none, instead of depending on the host.
          documentsDirectoryProvider.overrideWithValue(
            () async => throw const FileSystemException('no documents folder'),
          ),
        ],
        child: const JoesphApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('المستندات').first);
    await tester.pumpAndSettle();

    final button = find.text('تصدير ملخص PDF');
    expect(button, findsOneWidget);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();

    await tester.tap(button);
    // The export is a chain of awaits: the tap, then the failure, then the
    // toast on the overlay. pumpAndSettle can return before the overlay entry
    // has been built, so give it a few frames.
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(
      tester.takeException(),
      isNull,
      reason: 'the failure is handled, not thrown at the framework',
    );
    expect(
      find.text('معرفناش ننشئ الملف. جرّب تاني.'),
      findsOneWidget,
      reason: 'the user is told the export did not work',
    );

    // The toast takes itself off after two seconds; leave nothing pending.
    await tester.pump(const Duration(seconds: 3));
  });
}
