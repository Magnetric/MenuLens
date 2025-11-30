import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/menu_model.dart';
import 'storage_service.dart';

class LLMService {
  final StorageService _storage = StorageService();

  // New method: Step 1 - Get Structure Only
  Future<MenuResult> analyzeMenuStructure(List<String> imagePaths) async {
    final apiKey = await _storage.getApiKey();
    final targetLanguage = await _storage.getTargetLanguage();
    
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('API Key not found');
    }

    final String systemPrompt = '''
You are a menu structure analyzer. 
Analyze the menu images (which may be multiple pages of the same menu) and extract the sections and item names ONLY.
Combine items from all pages into a single logical structure.
Do NOT generate descriptions, history, or other details yet.
Translate the section titles to the target language ($targetLanguage).

Output JSON format:
{
  "restaurant_name": "Restaurant Name (if visible, else null)",
  "currency": "Identify the currency symbol used in the menu (e.g., \$, €, £, ¥, etc.) or null if not found. Use a single standard symbol if multiple formats appear.",
  "sections": [
    {
      "section_title": "Section Title (Translated to $targetLanguage)",
      "items": [
        { "name_original": "Item Name 1" },
        { "name_original": "Item Name 2" }
      ]
    }
  ]
}
''';

    return _callOpenAI(imagePaths, apiKey, systemPrompt);
  }

  // New method: Step 2 - Get Details for a Section
  Future<List<Dish>> analyzeMenuSection(List<String> imagePaths, String sectionTitle, List<String> itemNames, String? currency) async {
    final apiKey = await _storage.getApiKey();
    final targetLanguage = await _storage.getTargetLanguage();

    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('API Key not found');
    }

    // Construct a focused prompt for this section
    final itemsStr = itemNames.join(", ");
    final currencyPrompt = currency != null ? "Use '$currency' as the currency symbol." : "Extract currency symbol from image.";

    final String systemPrompt = '''
You are a menu expert. 
Focus ONLY on the items listed below from the section "$sectionTitle".
Items: [$itemsStr]

Target Language: $targetLanguage
Currency Instruction: $currencyPrompt

For EACH item, generate full details based on the menu images (look through all pages) and your knowledge:
1. translated_name: Translate to $targetLanguage.
2. price: Extract from image (number only).
3. currency: Use the instructed currency symbol.
4. short_intro:
   Provide 4–5 sentences (50–100 words) written in a factual, knowledge-based tone 
   rather than promotional language. 
   Focus on:
   - core flavor profile  
   - typical preparation methods  
   - regional variations  
   - key culinary characteristics  
   - texture, aroma, temperature, serving context  
   Write in $targetLanguage.
5. ingredients: Main ingredients list in $targetLanguage.
6. allergens: List of allergens (dairy, nuts, etc.).
7. history:
   Write 150–200 words in $targetLanguage using an informational 
   and culturally grounded tone.
   The content should:
   - trace the dish’s historical origin
   - describe its development across time or regions
   - highlight cultural symbolism, rituals, or social context
   - reference any historical periods, dynasties, migration patterns, 
   - include at least 2 separate paragraphs for readability
   Do NOT simplify or shorten the explanation; produce a fully developed,
   knowledge-based mini-article.
8. search_keywords: 5 English keywords for image search.

Output JSON format:
{
  "items": [
    {
      "name_original": "Exact original name from list",
      "translated_name": "...",
      "price": 12.5,
      "currency": "€",
      "short_intro": "...",
      "ingredients": ["..."],
      "allergens": ["..."],
      "history": "...",
      "search_keywords": ["..."]
    }
  ]
}
''';

    try {
      final result = await _callOpenAI(imagePaths, apiKey, systemPrompt);
      // The result.sections will likely contain one section with our items
      if (result.sections.isNotEmpty) {
        return result.sections.first.items;
      } else {
        return [];
      }
    } catch (e) {
      print("Error analyzing section $sectionTitle: $e");
      return [];
    }
  }

  // New method: Analyze Website Menu Content
  Future<MenuResult> analyzeWebsiteMenu(String websiteContent) async {
    final apiKey = await _storage.getApiKey();
    final targetLanguage = await _storage.getTargetLanguage();
    
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('API Key not found');
    }

    final String systemPrompt = '''
You are a menu analyzer.
Analyze the provided website text content and extract the menu structure and items.
Organize them into logical sections (e.g., Appetizers, Mains, Desserts).
Translate dish names and descriptions to $targetLanguage.

Extract the following for each dish:
- translated_name: Dish name in $targetLanguage
- name_original: Original dish name
- price: Numeric price
- currency: Currency symbol
- short_intro: Brief description in $targetLanguage
- ingredients: List of ingredients in $targetLanguage
- allergens: List of allergens in $targetLanguage (if mentioned)
- history: Brief cultural history or origin (if relevant, 1-2 sentences) in $targetLanguage
- search_keywords: 3-5 English keywords for finding images of this dish

Output JSON format:
{
  "restaurant_name": "Restaurant Name (if found)",
  "currency": "Currency Symbol",
  "sections": [
    {
      "section_title": "Section Title ($targetLanguage)",
      "items": [
        {
          "translated_name": "...",
          "name_original": "...",
          "price": 10.5,
          "short_intro": "...",
          "ingredients": ["..."],
          "allergens": ["..."],
          "history": "...",
          "search_keywords": ["..."]
        }
      ]
    }
  ]
}
''';

    final uri = Uri.parse('https://api.openai.com/v1/chat/completions');
    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $apiKey',
    };

    final body = jsonEncode({
      'model': 'gpt-4o', 
      'messages': [
        {
          'role': 'system',
          'content': systemPrompt,
        },
        {
          'role': 'user',
          'content': 'Website Content:\n$websiteContent',
        },
      ],
      'response_format': {'type': 'json_object'},
      'max_tokens': 4096,
    });

    try {
      final response = await http.post(uri, headers: headers, body: body);

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        final content = data['choices'][0]['message']['content'];
        
        String jsonStr = content;
        if (jsonStr.startsWith('```json')) {
          jsonStr = jsonStr.replaceAll('```json', '').replaceAll('```', '');
        }
        
        final jsonResult = jsonDecode(jsonStr);
        return MenuResult.fromJson(jsonResult);
      } else {
        throw Exception('Failed to analyze website: ${response.statusCode} ${response.body}');
      }
    } catch (e) {
      throw Exception('Error connecting to OpenAI: $e');
    }
  }

  Future<MenuResult> _callOpenAI(List<String> imagePaths, String apiKey, String systemPrompt) async {
    final uri = Uri.parse('https://api.openai.com/v1/chat/completions');
    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $apiKey',
    };

    // Build content list with text and multiple images
    List<Map<String, dynamic>> contentList = [
      {
        'type': 'text',
        'text': 'Analyze these menu images.',
      }
    ];

    for (String path in imagePaths) {
      final bytes = await File(path).readAsBytes();
      final base64Image = base64Encode(bytes);
      contentList.add({
        'type': 'image_url',
        'image_url': {
          'url': 'data:image/jpeg;base64,$base64Image',
        },
      });
    }

    final body = jsonEncode({
      'model': 'gpt-4o', 
      'messages': [
        {
          'role': 'system',
          'content': systemPrompt,
        },
        {
          'role': 'user',
          'content': contentList,
        },
      ],
      'response_format': {'type': 'json_object'},
      'max_tokens': 4096,
    });

    try {
      final response = await http.post(uri, headers: headers, body: body);

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        final content = data['choices'][0]['message']['content'];
        
        String jsonStr = content;
        if (jsonStr.startsWith('```json')) {
          jsonStr = jsonStr.replaceAll('```json', '').replaceAll('```', '');
        }
        
        final jsonResult = jsonDecode(jsonStr);
        
        // Handle case where analyzeMenuSection returns { "items": [...] } which doesn't match MenuResult structure directly
        // We can wrap it if needed or adjust logic.
        // Actually MenuResult expects { "restaurant_name": ..., "sections": [...] }
        // For section analysis, we might get just { "items": [...] }
        
        if (jsonResult.containsKey('items') && !jsonResult.containsKey('sections')) {
           // Wrap it to match MenuResult so we can reuse the parsing logic or return a partial result
           return MenuResult(
             sections: [
               MenuSection.fromJson({
                 "section_title": "Temp", 
                 "items": jsonResult['items']
               })
             ]
           );
        }

        // If it's structure analysis, it might contain currency at root which MenuResult.fromJson might miss if not updated
        // But MenuResult model might not have currency field at root yet.
        // Let's check MenuResult definition.
        // It doesn't have a root currency field.
        // But for passing it to step 2, we can return it as part of restaurantName or handle it differently?
        // Or better: Update MenuResult to hold global currency.
        
        return MenuResult.fromJson(jsonResult);
      } else {
        throw Exception('Failed to analyze: ${response.statusCode} ${response.body}');
      }
    } catch (e) {
      throw Exception('Error connecting to OpenAI: $e');
    }
  }

  Future<String> chatWithMenu(String message, List<Map<String, String>> history, MenuResult menuContext) async {
    final apiKey = await _storage.getApiKey();
    final targetLanguage = await _storage.getTargetLanguage();
    
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('API Key not found');
    }

    final menuJson = jsonEncode(menuContext.toJson());

    final systemPrompt = '''
You are a helpful dining assistant.
Here is the menu data the user is looking at:
$menuJson

Please answer the user's questions about this menu using $targetLanguage.
You can recommend dishes, explain ingredients, or help with dietary restrictions based on the menu data.
Be friendly and concise.
''';

    final uri = Uri.parse('https://api.openai.com/v1/chat/completions');
    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $apiKey',
    };

    List<Map<String, dynamic>> messages = [
      {'role': 'system', 'content': systemPrompt}
    ];
    
    for (var msg in history) {
      messages.add(msg);
    }
    
    messages.add({'role': 'user', 'content': message});

    final body = jsonEncode({
      'model': 'gpt-4o',
      'messages': messages,
    });

    try {
      final response = await http.post(uri, headers: headers, body: body);

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        return data['choices'][0]['message']['content'];
      } else {
        throw Exception('Failed to chat: ${response.statusCode} ${response.body}');
      }
    } catch (e) {
      throw Exception('Error connecting to OpenAI: $e');
    }
  }
}
