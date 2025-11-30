import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/menu_model.dart';

class HistoryService {
  Future<void> saveResult(MenuResult result) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final historyDir = Directory('${directory.path}/history');
      if (!await historyDir.exists()) {
        await historyDir.create(recursive: true);
      }

      final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-'); // Sanitize for filename
      final filename = 'menu_$timestamp.json';
      final file = File('${historyDir.path}/$filename');
      
      // Create a copy with timestamp
      final jsonMap = result.toJson();
      jsonMap['timestamp'] = timestamp;
      
      await file.writeAsString(jsonEncode(jsonMap));
    } catch (e) {
      print('Error saving history: $e');
    }
  }

  Future<List<MenuResult>> getHistory() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final historyDir = Directory('${directory.path}/history');
      if (!await historyDir.exists()) {
        return [];
      }

      final files = historyDir.listSync()
        ..sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified)); // Newest first

      List<MenuResult> results = [];
      for (var entity in files) {
        if (entity is File && entity.path.endsWith('.json')) {
          try {
            final content = await entity.readAsString();
            final jsonMap = jsonDecode(content);
            results.add(MenuResult.fromJson(jsonMap));
          } catch (e) {
            print('Error reading history file ${entity.path}: $e');
          }
        }
      }
      return results;
    } catch (e) {
      print('Error loading history: $e');
      return [];
    }
  }

  Future<void> deleteResult(String timestamp) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final historyDir = Directory('${directory.path}/history');
      if (!await historyDir.exists()) return;

      // We try to find the file that contains this timestamp or matches the filename pattern
      // Since we saved it as 'menu_$timestamp.json', we can try that first.
      // Note: We sanitized timestamp in saveResult, so we might need to handle that.
      // If older files didn't have sanitized timestamp, we might need to search.
      
      // Option 1: Direct filename (if we know format)
      final filename = 'menu_$timestamp.json';
      final file = File('${historyDir.path}/$filename');
      if (await file.exists()) {
        await file.delete();
        return;
      }

      // Option 2: Search by content (slower but safer if filename format changed)
      final files = historyDir.listSync();
      for (var entity in files) {
        if (entity is File && entity.path.endsWith('.json')) {
          try {
            final content = await entity.readAsString();
            final jsonMap = jsonDecode(content);
            if (jsonMap['timestamp'] == timestamp) {
              await entity.delete();
              return;
            }
          } catch (e) {
            // Ignore read errors
          }
        }
      }
    } catch (e) {
      print('Error deleting history item: $e');
    }
  }
}
