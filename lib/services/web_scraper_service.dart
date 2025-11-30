import 'package:http/http.dart' as http;

class WebScraperService {
  Future<String> fetchWebsiteContent(String urlString) async {
    try {
      final uri = Uri.parse(urlString);
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        // Simple cleaning: Remove HTML tags to get raw text
        // This reduces token usage and noise for the LLM
        String html = response.body;
        
        // Remove scripts and styles
        html = html.replaceAll(RegExp(r'<script\b[^>]*>([\s\S]*?)</script>', caseSensitive: false), '');
        html = html.replaceAll(RegExp(r'<style\b[^>]*>([\s\S]*?)</style>', caseSensitive: false), '');
        
        // Remove comments
        html = html.replaceAll(RegExp(r'<!--[\s\S]*?-->'), '');
        
        // Remove HTML tags but keep content
        String text = html.replaceAll(RegExp(r'<[^>]*>'), '\n');
        
        // Collapse multiple newlines
        text = text.replaceAll(RegExp(r'\n\s*\n+'), '\n');
        
        // Limit length to avoid context overflow (approx 15k chars)
        if (text.length > 15000) {
          text = text.substring(0, 15000);
        }
        
        return text.trim();
      } else {
        throw Exception('Failed to load website: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching website: $e');
    }
  }
}
