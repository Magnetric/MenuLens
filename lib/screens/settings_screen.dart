import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/storage_service.dart';
import '../services/translation_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _apiKeyController = TextEditingController();
  final _googleApiKeyController = TextEditingController();
  final _googleCxController = TextEditingController();
  final _storageService = StorageService();
  
  String _selectedProvider = 'openai';
  String _selectedTargetLanguage = 'Chinese (Simplified)';
  String _selectedUiLanguage = 'zh';
  String _selectedImageSearchProvider = 'google_custom'; // 'google_custom' or 'serpapi'
  
  bool _isLoading = true;
  bool _obscureApiKey = true;
  bool _obscureSearchKey = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final key = await _storageService.getApiKey();
    final provider = await _storageService.getProvider();
    final targetLang = await _storageService.getTargetLanguage();
    final uiLang = await _storageService.getUiLanguage();
    final imageProvider = await _storageService.getImageSearchProvider();
    final googleKey = await _storageService.getGoogleSearchApiKey();
    final googleCx = await _storageService.getGoogleSearchCx();

    setState(() {
      _apiKeyController.text = key ?? '';
      _selectedProvider = provider;
      _selectedTargetLanguage = targetLang;
      _selectedUiLanguage = uiLang;
      _selectedImageSearchProvider = imageProvider;
      _googleApiKeyController.text = googleKey ?? '';
      _googleCxController.text = googleCx ?? '';
      _isLoading = false;
    });
  }

  Future<void> _saveSettings() async {
    if (_formKey.currentState!.validate()) {
      await _storageService.saveApiKey(_apiKeyController.text.trim());
      await _storageService.saveProvider(_selectedProvider);
      await _storageService.saveTargetLanguage(_selectedTargetLanguage);
      await _storageService.saveUiLanguage(_selectedUiLanguage);
      
      await _storageService.saveImageSearchProvider(_selectedImageSearchProvider);
      await _storageService.saveGoogleSearchApiKey(_googleApiKeyController.text.trim());
      await _storageService.saveGoogleSearchCx(_googleCxController.text.trim());

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(TranslationService.get('save', _selectedUiLanguage))),
        );
        Navigator.pop(context, true);
      }
    }
  }

  Future<void> _pasteToController(TextEditingController controller) async {
    final clipboardData = await Clipboard.getData(Clipboard.kTextPlain);
    if (clipboardData != null && clipboardData.text != null) {
      setState(() {
        controller.text = clipboardData.text!;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    String t(String key) => TranslationService.get(key, _selectedUiLanguage);

    return Scaffold(
      appBar: AppBar(
        title: Text(t('settings')),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionHeader(t('language_settings')),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedUiLanguage,
                      decoration: InputDecoration(
                        labelText: t('ui_language'),
                        border: const OutlineInputBorder(),
                      ),
                      items: TranslationService.supportedLanguages.map((lang) {
                        return DropdownMenuItem(
                          value: lang['code'],
                          child: Text(lang['name']!),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _selectedUiLanguage = value;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedTargetLanguage,
                      decoration: InputDecoration(
                        labelText: t('menu_language'),
                        border: const OutlineInputBorder(),
                      ),
                      items: TranslationService.supportedLanguages.map((lang) {
                        return DropdownMenuItem(
                          value: lang['name'], // Store name for prompt
                          child: Text(lang['name']!),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _selectedTargetLanguage = value;
                          });
                        }
                      },
                    ),

                    const SizedBox(height: 24),
                    _buildSectionHeader(t('ai_settings')),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedProvider,
                      decoration: InputDecoration(
                        labelText: t('provider'),
                        border: const OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'openai', child: Text('OpenAI (GPT-4o)')),
                        DropdownMenuItem(value: 'gemini', child: Text('Google Gemini')),
                        DropdownMenuItem(value: 'qwen', child: Text('Qwen (通义千问)')),
                      ],
                      onChanged: (value) => setState(() => _selectedProvider = value!),
                    ),
                    const SizedBox(height: 16),
                    _buildPasswordField(
                      controller: _apiKeyController,
                      label: t('api_key'),
                      obscure: _obscureApiKey,
                      onToggleObscure: () => setState(() => _obscureApiKey = !_obscureApiKey),
                      validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                    ),

                    const SizedBox(height: 24),
                    _buildSectionHeader(t('google_search_settings')),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedImageSearchProvider,
                      decoration: const InputDecoration(
                        labelText: 'Image Search Provider',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'google_custom', 
                          child: Text('Google Custom Search (API Key + CX)'),
                        ),
                        DropdownMenuItem(
                          value: 'serpapi', 
                          child: Text('SerpAPI (API Key Only)'),
                        ),
                        DropdownMenuItem(
                          value: 'baidu', 
                          child: Text('Baidu Image Search (Coming Soon)'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _selectedImageSearchProvider = value;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    _buildPasswordField(
                      controller: _googleApiKeyController,
                      label: _selectedImageSearchProvider == 'serpapi' 
                          ? 'SerpAPI Key' 
                          : t('search_api_key'),
                      obscure: _obscureSearchKey,
                      onToggleObscure: () => setState(() => _obscureSearchKey = !_obscureSearchKey),
                      helperText: 'Optional: For retrieving real food images',
                    ),
                    
                    // Only show CX field if using Google Custom Search
                    if (_selectedImageSearchProvider == 'google_custom') ...[
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _googleCxController,
                        decoration: InputDecoration(
                          labelText: t('search_cx'),
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.content_paste),
                            onPressed: () => _pasteToController(_googleCxController),
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _saveSettings,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                          foregroundColor: Colors.white,
                        ),
                        child: Text(t('save'), style: const TextStyle(fontSize: 18)),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Text(
        title,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String label,
    required bool obscure,
    required VoidCallback onToggleObscure,
    String? helperText,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        helperText: helperText,
        border: const OutlineInputBorder(),
        suffixIcon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(obscure ? Icons.visibility : Icons.visibility_off),
              onPressed: onToggleObscure,
            ),
            IconButton(
              icon: const Icon(Icons.content_paste),
              onPressed: () => _pasteToController(controller),
            ),
          ],
        ),
      ),
      obscureText: obscure,
      validator: validator,
    );
  }
  
  @override
  void dispose() {
    _apiKeyController.dispose();
    _googleApiKeyController.dispose();
    _googleCxController.dispose();
    super.dispose();
  }
}
