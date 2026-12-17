import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'data/db/app_database.dart';
import 'core/notifications/notification_service.dart';
import 'data/repositories/drift_category_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
