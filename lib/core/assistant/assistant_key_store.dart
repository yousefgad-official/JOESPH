import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Where the assistant's API key is kept.
///
/// The database is exported as a backup and read by the backup tools, so a key
/// stored there would travel with every copy the user shares. The key belongs in
/// the platform keystore instead.
abstract class AssistantKeyStore {
  Future<String> read();

  Future<void> write(String value);

  Future<void> clear();
}

/// The real store: the operating system's keystore for this app.
class SecureAssistantKeyStore implements AssistantKeyStore {
  const SecureAssistantKeyStore();

  static const String _entry = 'assistant_api_key';
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  @override
  Future<String> read() async => await _storage.read(key: _entry) ?? '';

  @override
  Future<void> write(String value) async {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      await _storage.delete(key: _entry);
      return;
    }
    await _storage.write(key: _entry, value: trimmed);
  }

  @override
  Future<void> clear() => _storage.delete(key: _entry);
}

/// A store that keeps the key in memory, for tests and for the desktop build
/// before a keystore is available.
class InMemoryAssistantKeyStore implements AssistantKeyStore {
  InMemoryAssistantKeyStore([this._value = '']);

  String _value;

  @override
  Future<String> read() async => _value;

  @override
  Future<void> write(String value) async => _value = value.trim();

  @override
  Future<void> clear() async => _value = '';
}
