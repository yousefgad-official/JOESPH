import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_settings_repository.dart';
import 'package:joesph/domain/models/app_settings.dart';

void main() {
  late AppDatabase database;
  late DriftSettingsRepository settings;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    settings = DriftSettingsRepository(database);
  });

  tearDown(() => database.close());

  test('notification permission explanation is shown only once', () async {
    expect((await settings.read()).notificationPermissionPrompted, isFalse);

    await settings.write(
      const AppSettings(notificationPermissionPrompted: true),
    );

    expect((await settings.read()).notificationPermissionPrompted, isTrue);
  });
}
