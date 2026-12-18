import '../../domain/repositories/settings_repository.dart';
import '../assistant/assistant_key_store.dart';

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
  }
}
