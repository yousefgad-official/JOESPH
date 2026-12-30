import 'package:drift/native.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/app/app.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/core/notifications/quick_add_shortcut.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_category_repository.dart';
import 'package:joesph/features/notes/note_editor_page.dart';
import 'package:material_ui/material_ui.dart';

/// Pressing "new note" in the notification shade lands on a blank note, which is
/// the whole point of the shortcut: the thought is written where it happened.
void main() {
  late AppDatabase db;

  setUp(() async {
    QuickAddShortcut.reset();
    db = AppDatabase(NativeDatabase.memory());
    await DriftCategoryRepository(db).ensureDefaults();
  });

  tearDown(() async {
    QuickAddShortcut.reset();
    await db.close();
  });

  testWidgets('the shortcut opens a blank note', (tester) async {
    tester.view.physicalSize = const Size(1400, 2600);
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
        ],
        child: const JoesphApp(),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(find.byType(NoteEditorPage), findsNothing);

    QuickAddShortcut.handle(
      const NotificationResponse(
        notificationResponseType:
            NotificationResponseType.selectedNotificationAction,
        id: QuickAddShortcut.notificationId,
        actionId: QuickAddShortcut.actionId,
        payload: QuickAddShortcut.payload,
      ),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }

    expect(find.byType(NoteEditorPage), findsOneWidget);
  });
}
