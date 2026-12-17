import '../models/assistant.dart';

abstract class AssistantRepository {
  Stream<List<AssistantMessage>> watchMessages();

  Future<void> addMessage(String role, String content);

  Future<void> clearMessages();

  Stream<AssistantConfig> watchConfig();

  Future<void> saveConfig(AssistantConfig config);
}
