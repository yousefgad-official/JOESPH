import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:media_kit/media_kit.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'data/db/app_database.dart';
import 'core/notifications/notification_service.dart';
import 'data/repositories/drift_category_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The video player decodes locally; this loads its engine once.
  MediaKit.ensureInitialized();
  await initializeDateFormatting('ar');
  await initializeDateFormatting('en');
  await NotificationService.initialize();

  final database = AppDatabase.file();
  // Starter categories so the first transaction can be recorded immediately.
  await DriftCategoryRepository(database).ensureDefaults();

  runApp(
    ProviderScope(
      overrides: [databaseProvider.overrideWithValue(database)],
      child: const JoesphApp(),
    ),
  );
}
