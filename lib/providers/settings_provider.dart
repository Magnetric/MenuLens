import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsProvider with ChangeNotifier {
  static const String _apiKeyKey = 'llm_api_key';
  static const String _providerKey = 'llm_provider';
  static const String _modelKey = 'llm_model';
  static const String _baseUrlKey = 'llm_base_url';

  String? _apiKey;
  String _provider = 'OpenAI';
  String _model = 'gpt-4o';
  String _baseUrl = 'https://api.openai.com/v1';

  String? get apiKey => _apiKey;
  String get provider => _provider;
  String get model => _model;
  String get baseUrl => _baseUrl;

  bool get isConfigured => _apiKey != null && _apiKey!.isNotEmpty;

  SettingsProvider() {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _apiKey = prefs.getString(_apiKeyKey);
    _provider = prefs.getString(_providerKey) ?? 'OpenAI';
    _model = prefs.getString(_modelKey) ?? 'gpt-4o';
    _baseUrl = prefs.getString(_baseUrlKey) ?? 'https://api.openai.com/v1';
    notifyListeners();
  }

  Future<void> setSettings({
    required String apiKey,
    required String provider,
    required String model,
    required String baseUrl,
  }) async {
    _apiKey = apiKey;
    _provider = provider;
    _model = model;
    _baseUrl = baseUrl;
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_apiKeyKey, apiKey);
    await prefs.setString(_providerKey, provider);
    await prefs.setString(_modelKey, model);
    await prefs.setString(_baseUrlKey, baseUrl);
    notifyListeners();
  }

  Future<void> clearSettings() async {
    _apiKey = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_apiKeyKey);
    notifyListeners();
  }
}
