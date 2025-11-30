import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/menu_model.dart';
import '../services/mock_data_service.dart';
import '../services/translation_service.dart';
import '../services/storage_service.dart';
import '../services/llm_service.dart';
import '../services/image_search_service.dart';
import '../services/history_service.dart';
import 'dish_detail_screen.dart';
import 'chat_screen.dart';

class HomeScreen extends StatefulWidget {
  final MenuResult? menuResult;
  final List<String>? imagePaths; // Changed from single String? imagePath
  
  const HomeScreen({super.key, this.menuResult, this.imagePaths});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late MenuResult _menuData;
  String _uiLanguage = 'zh';
  final _storageService = StorageService();
  final _llmService = LLMService();
  final _imageSearchService = ImageSearchService();
  final _historyService = HistoryService();
  
  // Track loading state of each section
  final Map<String, bool> _sectionLoading = {};

  @override
  void initState() {
    super.initState();
    _menuData = widget.menuResult ?? MockDataService.getMenu();
    
    // Initialize loading states if we are analyzing
    if (widget.imagePaths != null && widget.imagePaths!.isNotEmpty) {
      for (var section in _menuData.sections) {
        _sectionLoading[section.title] = true;
      }
      _startProgressiveAnalysis();
    }

    _loadUiLanguage();
  }

  Future<void> _loadUiLanguage() async {
    final lang = await _storageService.getUiLanguage();
    if (mounted) {
      setState(() {
        _uiLanguage = lang;
      });
    }
  }

  Future<void> _startProgressiveAnalysis() async {
    if (widget.imagePaths == null || widget.imagePaths!.isEmpty) return;

    // Create a copy of tasks to run in parallel
    List<Future<void>> tasks = [];

    for (int i = 0; i < _menuData.sections.length; i++) {
      tasks.add(_processSection(i));
    }

    await Future.wait(tasks);
    
    // Save history when all done
    await _historyService.saveResult(_menuData);
  }

  Future<void> _processSection(int index) async {
    final section = _menuData.sections[index];
    final originalItemNames = section.items.map((e) => e.originalName).toList();

    try {
      // Step 2: Get detailed info for this section
      final detailedDishes = await _llmService.analyzeMenuSection(
        widget.imagePaths!, // Pass list of images
        section.title, 
        originalItemNames,
        _menuData.currency // Pass global currency
      );

      if (!mounted) return;

      // Update state with detailed dishes
      setState(() {
        _menuData.sections[index] = MenuSection(
          title: section.title,
          items: detailedDishes,
        );
        _sectionLoading[section.title] = false;
      });

      // Step 3: Search images for these dishes (background)
      _fetchImagesForSection(index);

    } catch (e) {
      print("Error processing section ${section.title}: $e");
      if (mounted) {
        setState(() {
          _sectionLoading[section.title] = false;
        });
      }
    }
  }

  Future<void> _fetchImagesForSection(int sectionIndex) async {
    final section = _menuData.sections[sectionIndex];
    
    for (var dish in section.items) {
      if (dish.searchKeywords.isNotEmpty) {
        try {
          final images = await _imageSearchService.searchImages(dish.searchKeywords.join(' '));
          if (images.isNotEmpty && mounted) {
            setState(() {
              dish.imageUrls.addAll(images);
            });
          }
        } catch (e) {
          print("Failed to fetch images for ${dish.name}: $e");
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    String t(String key) => TranslationService.get(key, _uiLanguage);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _menuData.restaurantName ?? t('result_title'),
          style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: DefaultTabController(
              length: _menuData.sections.length,
              child: Column(
                children: [
                  TabBar(
                    isScrollable: true,
                    labelColor: Colors.orange,
                    unselectedLabelColor: Colors.grey,
                    indicatorColor: Colors.orange,
                    tabs: _menuData.sections.map((section) {
                      // Show a small dot if loading
                      if (_sectionLoading[section.title] == true) {
                        return Tab(
                          child: Row(
                            children: [
                              Text(section.title),
                              const SizedBox(width: 8),
                              const SizedBox(
                                width: 8, 
                                height: 8, 
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.orange)
                              ),
                            ],
                          ),
                        );
                      }
                      return Tab(text: section.title);
                    }).toList(),
                  ),
                  Expanded(
                    child: TabBarView(
                      children: _menuData.sections.map((section) {
                        if (_sectionLoading[section.title] == true) {
                          return const Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CircularProgressIndicator(color: Colors.orange),
                                SizedBox(height: 16),
                                Text("Analyzing section..."),
                              ],
                            ),
                          );
                        }
                        return _buildDishGrid(section.items);
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ChatScreen(
                menuContext: _menuData,
                uiLanguage: _uiLanguage,
              ),
            ),
          );
        },
        backgroundColor: Colors.orange,
        child: const Icon(Icons.auto_awesome, color: Colors.white),
      ),
    );
  }

  Widget _buildDishGrid(List<Dish> dishes) {
    if (dishes.isEmpty) {
      return const Center(child: Text("No items in this section"));
    }
    
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: dishes.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 0.70,
      ),
      itemBuilder: (context, index) {
        return _buildDishCard(context, dishes[index]);
      },
    );
  }

  Widget _buildDishCard(BuildContext context, Dish dish) {
    String t(String key) => TranslationService.get(key, _uiLanguage);

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => DishDetailScreen(dish: dish, uiLanguage: _uiLanguage),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              spreadRadius: 1,
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (dish.imageUrls.isNotEmpty)
                    CachedNetworkImage(
                      imageUrl: dish.imageUrls.first,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(
                        color: Colors.grey[200],
                        child: const Center(child: CircularProgressIndicator()),
                      ),
                      errorWidget: (context, url, error) => Container(
                        color: Colors.orange,
                        child: Center(
                            child: Text(t('no_image'), 
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.white)
                            )
                        ),
                      ),
                    )
                  else
                    Container(
                      color: Colors.orange,
                      child: Center(
                          child: Text(t('no_image'), 
                              textAlign: TextAlign.center, 
                              style: const TextStyle(color: Colors.white)
                          )
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (dish.price != null)
                      Text(
                        '${dish.currency ?? ''}${dish.price!.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: Colors.deepOrange,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      dish.name.isNotEmpty ? dish.name : dish.originalName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      dish.originalName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
