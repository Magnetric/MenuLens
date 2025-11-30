import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import '../services/history_service.dart';
import '../models/menu_model.dart';
import '../services/translation_service.dart';
import '../services/storage_service.dart';
import 'home_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _historyService = HistoryService();
  final _storageService = StorageService();
  String _uiLanguage = 'zh';
  List<MenuResult> _history = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final lang = await _storageService.getUiLanguage();
    final history = await _historyService.getHistory();
    setState(() {
      _uiLanguage = lang;
      _history = history;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(TranslationService.get('history', _uiLanguage)),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _history.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.history, size: 64, color: Colors.grey),
                      const SizedBox(height: 16),
                      Text(TranslationService.get('no_history', _uiLanguage),
                          style: const TextStyle(color: Colors.grey, fontSize: 16)),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: _history.length,
                  itemBuilder: (context, index) {
                    final result = _history[index];
                    final date = result.timestamp != null
                        ? DateTime.tryParse(result.timestamp!)
                        : null;
                    
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      clipBehavior: Clip.antiAlias,
                      child: Slidable(
                        key: Key(result.timestamp ?? index.toString()),
                        endActionPane: ActionPane(
                          motion: const ScrollMotion(),
                          extentRatio: 0.2,
                          children: [
                            SlidableAction(
                              onPressed: (context) async {
                                final bool? confirmed = await showDialog<bool>(
                                  context: this.context,
                                  builder: (BuildContext context) {
                                    return AlertDialog(
                                      title: Text(TranslationService.get('delete', _uiLanguage)),
                                      content: Text(TranslationService.get('confirm_delete', _uiLanguage)),
                                      actions: <Widget>[
                                        TextButton(
                                          onPressed: () => Navigator.of(context).pop(false),
                                          child: Text(TranslationService.get('cancel', _uiLanguage)),
                                        ),
                                        TextButton(
                                          onPressed: () => Navigator.of(context).pop(true),
                                          child: Text(TranslationService.get('confirm', _uiLanguage), style: const TextStyle(color: Colors.red)),
                                        ),
                                      ],
                                    );
                                  },
                                );

                                if (confirmed == true) {
                                  if (result.timestamp != null) {
                                    await _historyService.deleteResult(result.timestamp!);
                                  }
                                  setState(() {
                                    _history.removeAt(index);
                                  });
                                }
                              },
                              backgroundColor: Colors.red,
                              foregroundColor: Colors.white,
                              icon: Icons.delete,
                              label: TranslationService.get('delete', _uiLanguage),
                            ),
                          ],
                        ),
                        child: ListTile(
                          leading: Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: Colors.orange.shade100,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.restaurant, color: Colors.orange),
                          ),
                          title: Text(
                            result.restaurantName ?? "Menu",
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            date != null 
                                ? "${date.year}-${date.month}-${date.day} ${date.hour}:${date.minute}" 
                                : "Unknown Date",
                          ),
                          trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => HomeScreen(menuResult: result),
                              ),
                            );
                          },
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

