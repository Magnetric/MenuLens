import 'dart:convert';
import 'package:http/http.dart' as http;
import 'storage_service.dart';

class ImageSearchService {
  final StorageService _storage = StorageService();

  Future<List<String>> searchImages(String query) async {
    final provider = await _storage.getImageSearchProvider();
    final apiKey = await _storage.getGoogleSearchApiKey();

    if (apiKey == null || apiKey.isEmpty) {
      print('Image Search API Key not configured');
      return [];
    }

    if (provider == 'serpapi') {
      return _searchWithSerpApi(query, apiKey);
    } else {
      // Default to Google Custom Search
      final cx = await _storage.getGoogleSearchCx();
      if (cx == null || cx.isEmpty) {
        print('Google Custom Search CX not configured');
        return [];
      }
      return _searchWithGoogleCustomSearch(query, apiKey, cx);
    }
  }

  Future<List<String>> _searchWithGoogleCustomSearch(String query, String apiKey, String cx) async {
    final uri = Uri.parse(
        'https://www.googleapis.com/customsearch/v1?q=$query&cx=$cx&key=$apiKey&searchType=image&num=3');

    try {
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final items = data['items'] as List<dynamic>?;

        if (items != null) {
          return items
              .map((item) => item['link'] as String)
              .toList();
        }
      } else {
        print('Google Custom Search failed: ${response.statusCode} ${response.body}');
      }
    } catch (e) {
      print('Error searching images (Google Custom): $e');
    }
    return [];
  }

  Future<List<String>> _searchWithSerpApi(String query, String apiKey) async {
    // SerpAPI Google Images Search
    final uri = Uri.parse(
        'https://serpapi.com/search.json?engine=google_images&q=$query&api_key=$apiKey&num=3');

    try {
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final imagesResults = data['images_results'] as List<dynamic>?;

        if (imagesResults != null) {
          return imagesResults
              .take(3)
              .map((item) => item['original'] as String? ?? item['thumbnail'] as String)
              .toList();
        }
      } else {
        print('SerpAPI failed: ${response.statusCode} ${response.body}');
      }
    } catch (e) {
      print('Error searching images (SerpAPI): $e');
    }
    return [];
  }
}
