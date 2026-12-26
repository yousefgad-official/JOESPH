import '../models/assistant.dart';

abstract class AssistantRepository {
  Stream<List<AssistantMessage>> watchMessages();

  /// Stores a message and returns its id, so a reply that is still being
  /// written can be filled in as it arrives.
  Future<String> addMessage(String role, String content);

  /// Replaces the text of a message that is still streaming.
  Future<void> updateMessage(String id, String content);

  Future<void> clearMessages();

  Stream<AssistantConfig> watchConfig();

  Future<void> saveConfig(AssistantConfig config);
}
