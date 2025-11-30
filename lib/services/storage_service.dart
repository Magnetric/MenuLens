import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const String _apiKeyKey = 'api_key';
  static const String _providerKey = 'llm_provider';
  static const String _targetLanguageKey = 'target_language';
  static const String _uiLanguageKey = 'ui_language';
  
  static const String _imageSearchProviderKey = 'image_search_provider'; // 'google_custom' or 'serpapi'
  static const String _googleSearchApiKeyKey = 'google_search_api_key';
  static const String _googleSearchCxKey = 'google_search_cx';

  Future<void> saveApiKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_apiKeyKey, key);
  }

  Future<String?> getApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_apiKeyKey);
  }

  Future<void> saveProvider(String provider) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_providerKey, provider);
  }

  Future<String> getProvider() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_providerKey) ?? 'openai';
  }

  Future<void> saveTargetLanguage(String language) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_targetLanguageKey, language);
  }

  Future<String> getTargetLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_targetLanguageKey) ?? 'Chinese (Simplified)';
  }

  Future<void> saveUiLanguage(String languageCode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_uiLanguageKey, languageCode);
  }

  Future<String> getUiLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_uiLanguageKey) ?? 'zh';
  }

  Future<void> saveImageSearchProvider(String provider) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_imageSearchProviderKey, provider);
  }

  Future<String> getImageSearchProvider() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_imageSearchProviderKey) ?? 'google_custom'; 
  }

  Future<void> saveGoogleSearchApiKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_googleSearchApiKeyKey, key);
  }

  Future<String?> getGoogleSearchApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_googleSearchApiKeyKey);
  }

  Future<void> saveGoogleSearchCx(String cx) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_googleSearchCxKey, cx);
  }

  Future<String?> getGoogleSearchCx() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_googleSearchCxKey);
  }

  Future<bool> hasApiKey() async {
    final key = await getApiKey();
    return key != null && key.isNotEmpty;
  }
}
