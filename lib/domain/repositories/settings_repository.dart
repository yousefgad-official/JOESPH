import '../models/app_settings.dart';

abstract class SettingsRepository {
  Stream<AppSettings> watch();

  Future<AppSettings> read();

  Future<void> write(AppSettings settings);

  /// Clears every record the user created. Used by "delete all data".
  Future<void> deleteAllData();
}
