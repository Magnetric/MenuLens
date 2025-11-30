import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/menu_model.dart';
import '../services/translation_service.dart';

class DishDetailScreen extends StatefulWidget {
  final Dish dish;
  final String uiLanguage;

  const DishDetailScreen({
    super.key, 
    required this.dish,
    this.uiLanguage = 'zh',
  });

  @override
  State<DishDetailScreen> createState() => _DishDetailScreenState();
}

class _DishDetailScreenState extends State<DishDetailScreen> {
  int _currentPage = 0;

  @override
  Widget build(BuildContext context) {
    String t(String key) => TranslationService.get(key, widget.uiLanguage);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300.0,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: widget.dish.imageUrls.isNotEmpty
                  ? Stack(
                      alignment: Alignment.bottomCenter,
                      children: [
                        PageView.builder(
                          itemCount: widget.dish.imageUrls.length,
                          onPageChanged: (index) {
                            setState(() {
                              _currentPage = index;
                            });
                          },
                          itemBuilder: (context, index) {
                            return CachedNetworkImage(
                              imageUrl: widget.dish.imageUrls[index],
                              fit: BoxFit.cover,
                              placeholder: (context, url) => Container(
                                color: Colors.grey[200],
                                child: const Center(child: CircularProgressIndicator()),
                              ),
                              errorWidget: (context, url, error) => Container(
                                color: Colors.orange,
                                child: Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.image_not_supported, size: 50, color: Colors.white),
                                      const SizedBox(height: 10),
                                      Text(t('no_image'), style: const TextStyle(color: Colors.white, fontSize: 20)),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                        if (widget.dish.imageUrls.length > 1)
                          Positioned(
                            bottom: 16,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(widget.dish.imageUrls.length, (index) {
                                return Container(
                                  width: 8.0,
                                  height: 8.0,
                                  margin: const EdgeInsets.symmetric(horizontal: 4.0),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: _currentPage == index
                                        ? Colors.white
                                        : Colors.white.withOpacity(0.5),
                                  ),
                                );
                              }),
                            ),
                          ),
                      ],
                    )
                  : Container(
                      color: Colors.orange,
                      child: Center(
                        child: Text(t('no_image'), style: const TextStyle(color: Colors.white, fontSize: 24)),
                      ),
                    ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.dish.name,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              widget.dish.originalName,
                              style: TextStyle(
                                fontSize: 18,
                                fontStyle: FontStyle.italic,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (widget.dish.price != null)
                        Text(
                          '${widget.dish.currency ?? ''}${widget.dish.price!.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.deepOrange,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    widget.dish.description,
                    style: const TextStyle(fontSize: 16, height: 1.5, color: Colors.black87),
                  ),
                  const SizedBox(height: 24),
                  _buildSectionTitle(Icons.info_outline, t('ingredients')),
                  const SizedBox(height: 12),
                  if (widget.dish.ingredients.isNotEmpty)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: widget.dish.ingredients.map((ingredient) {
                        return Chip(
                          label: Text(ingredient),
                          backgroundColor: Colors.grey[100],
                          side: BorderSide.none,
                        );
                      }).toList(),
                    )
                  else
                     const Text("-", style: TextStyle(color: Colors.grey)),

                  if (widget.dish.allergens.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    _buildSectionTitle(Icons.warning_amber_rounded, t('allergens'), color: Colors.red),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: widget.dish.allergens.map((allergen) {
                        return Chip(
                          label: Text(allergen, style: const TextStyle(color: Colors.red)),
                          backgroundColor: Colors.red[50],
                          side: BorderSide.none,
                        );
                      }).toList(),
                    ),
                  ],
                  const SizedBox(height: 24),
                  _buildSectionTitle(Icons.menu_book, t('history_story'), color: Colors.black87),
                  const SizedBox(height: 12),
                  Text(
                    widget.dish.history.isNotEmpty ? widget.dish.history : "-",
                    style: TextStyle(fontSize: 15, height: 1.3, color: Colors.grey[800]),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(IconData icon, String title, {Color color = Colors.black54}) {
    return Row(
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}
