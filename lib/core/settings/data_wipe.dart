import '../../domain/repositories/settings_repository.dart';
import '../assistant/assistant_key_store.dart';
import '../backup/auto_backup.dart';

/// "Delete all data": the records in the database and the secrets that live
/// outside it.
///
/// The assistant's API key is kept in the platform keystore, not in the
/// database, so wiping the database alone left the key behind.
class DataWipe {
  const DataWipe(this._settings, this._keyStore);

  final SettingsRepository _settings;
  final AssistantKeyStore _keyStore;

  Future<void> run() async {
    await _settings.deleteAllData();
    await _keyStore.clear();
    // The automatic backup password lives in the platform store too. The files
    // it opened stay on the device, but the app has no business keeping a
    // password for a database it just emptied.
    await AutoBackup.forgetPassword();
  }
}
