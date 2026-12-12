import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/action_item.dart';

abstract class TaskRepository {
  Future<List<ActionItem>> loadTasks();
  Future<void> saveTasks(List<ActionItem> tasks);

  Future<VoiceSettings> loadSettings();
  Future<void> saveSettings(VoiceSettings settings);

  Future<String?> loadApiKey(AiProvider provider);
  Future<void> saveApiKey(AiProvider provider, String apiKey);
  Future<void> deleteApiKey(AiProvider provider);
}

class LocalTaskRepository implements TaskRepository {
  LocalTaskRepository({
    this._prefs,
    FlutterSecureStorage? secureStorage,
  }) : _secureStorage = secureStorage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  static const _tasksKey = 'voicedrop_tasks_v1';
  static const _aiEnabledKey = 'voicedrop_ai_enabled_v1';
  static const _providerKey = 'voicedrop_ai_provider_v1';
  static const _hapticsKey = 'voicedrop_haptics_v1';
  static const _notificationsKey = 'voicedrop_notifications_v1';

  SharedPreferences? _prefs;
  final FlutterSecureStorage _secureStorage;

  Future<SharedPreferences> _getPrefs() async =>
      _prefs ??= await SharedPreferences.getInstance();

  String _apiKeyStorageKey(AiProvider provider) =>
      'voicedrop_api_key_${provider.name}';

  @override
  Future<List<ActionItem>> loadTasks() async {
    final prefs = await _getPrefs();
    final raw = prefs.getString(_tasksKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      return ActionItem.decodeList(raw);
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> saveTasks(List<ActionItem> tasks) async {
    final prefs = await _getPrefs();
    await prefs.setString(_tasksKey, ActionItem.encodeList(tasks));
  }

  @override
  Future<VoiceSettings> loadSettings() async {
    final prefs = await _getPrefs();
    final providerName = prefs.getString(_providerKey) ?? AiProvider.gemini.name;
    final provider = AiProvider.values.firstWhere(
      (p) => p.name == providerName,
      orElse: () => AiProvider.gemini,
    );
    final apiKey = await loadApiKey(provider);

    return VoiceSettings(
      aiEnabled: prefs.getBool(_aiEnabledKey) ?? false,
      provider: provider,
      hapticsEnabled: prefs.getBool(_hapticsKey) ?? true,
      notificationsEnabled: prefs.getBool(_notificationsKey) ?? true,
      hasApiKey: apiKey != null && apiKey.trim().isNotEmpty,
    );
  }

  @override
  Future<void> saveSettings(VoiceSettings settings) async {
    final prefs = await _getPrefs();
    await prefs.setBool(_aiEnabledKey, settings.aiEnabled);
    await prefs.setString(_providerKey, settings.provider.name);
    await prefs.setBool(_hapticsKey, settings.hapticsEnabled);
    await prefs.setBool(_notificationsKey, settings.notificationsEnabled);
  }

  @override
  Future<String?> loadApiKey(AiProvider provider) async {
    try {
      return await _secureStorage.read(key: _apiKeyStorageKey(provider));
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveApiKey(AiProvider provider, String apiKey) async {
    await _secureStorage.write(
      key: _apiKeyStorageKey(provider),
      value: apiKey.trim(),
    );
  }

  @override
  Future<void> deleteApiKey(AiProvider provider) async {
    await _secureStorage.delete(key: _apiKeyStorageKey(provider));
  }
}
