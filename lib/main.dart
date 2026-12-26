import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'core/bootstrap/startup_tasks.dart';
import 'core/notifications/notification_service.dart';
import 'data/db/app_database.dart';

Future<void> main([List<String> args = const <String>[]]) async {
  WidgetsFlutterBinding.ensureInitialized();
  // The Windows build cannot be driven by an integration test the way the
  // emulator can, so the release job starts it once with this flag to prove a
  // real system notification appears. It posts one toast and exits.
  if (args.contains('--proof-toast')) {
    await NotificationService.initialize();
    await NotificationService.showNow(
      id: 990200,
      title: 'JOESPH',
      body: 'إشعار ويندوز: التذكيرات بتشتغل على الجهاز',
      kind: NotificationKind.event,
    );
    await Future<void>.delayed(const Duration(seconds: 15));
    return;
  }

  // Only the date formats are awaited before the first frame: they are pure
  // Dart, they cannot fail, and the first build needs them.
  await initializeDateFormatting('ar');
  await initializeDateFormatting('en');

  // The database handle is created here, without touching the file, so the
  // first build already has it.
  AppDatabase? database;
  Object? failure;
  try {
    database = AppDatabase.file();
  } catch (error) {
    failure = error;
  }

  final opened = database;
  if (opened == null) {
    runApp(StartupFailureApp(error: failure ?? 'unknown'));
    return;
  }

  runApp(
    ProviderScope(
      overrides: [databaseProvider.overrideWithValue(opened)],
      child: const JoesphApp(),
    ),
  );

  // Everything that talks to the platform runs after the app has painted, so a
  // step that fails or hangs shows up as a missing feature, never as a launch
  // window that never draws. 0.2.0 ran this before runApp and shipped a screen
  // that never painted.
  unawaited(runStartupTasks(opened));
}
