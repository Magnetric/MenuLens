class Dish {
  final String name; // translated_name
  final String originalName; // name_original
  final String description; // short_intro
  final List<String> ingredients;
  final List<String> allergens;
  final String history;
  final List<String> searchKeywords;
  final List<String> imageUrls;
  
  final double? price; 
  final String? currency;

  Dish({
    required this.name,
    required this.originalName,
    required this.description,
    required this.ingredients,
    required this.allergens,
    required this.history,
    required this.searchKeywords,
    required this.imageUrls,
    this.price,
    this.currency,
  });

  factory Dish.fromJson(Map<String, dynamic> json) {
    // Helper to parse price safely
    double? parsePrice(dynamic val) {
      if (val == null) return null;
      if (val is num) return val.toDouble();
      if (val is String) {
        // Remove currency symbols and parse
        String clean = val.replaceAll(RegExp(r'[^0-9.]'), '');
        return double.tryParse(clean);
      }
      return null;
    }

    return Dish(
      name: json['translated_name'] ?? '',
      originalName: json['name_original'] ?? '',
      description: (json['short_intro'] ?? '').replaceAll(r'\n', '\n'),
      ingredients: List<String>.from(json['ingredients'] ?? []),
      allergens: List<String>.from(json['allergens'] ?? []),
      history: (json['history'] ?? '').replaceAll(r'\n', '\n'),
      searchKeywords: List<String>.from(json['search_keywords'] ?? []),
      imageUrls: List<String>.from(json['image_urls'] ?? []),
      price: parsePrice(json['price']), 
      currency: json['currency'],
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'translated_name': name,
      'name_original': originalName,
      'short_intro': description,
      'ingredients': ingredients,
      'allergens': allergens,
      'history': history,
      'search_keywords': searchKeywords,
      'image_urls': imageUrls,
      'price': price,
      'currency': currency,
    };
  }
}

class MenuSection {
  final String title;
  final List<Dish> items;

  MenuSection({
    required this.title,
    required this.items,
  });

  factory MenuSection.fromJson(Map<String, dynamic> json) {
    return MenuSection(
      title: json['section_title'] ?? 'Uncategorized',
      items: (json['items'] as List<dynamic>?)
              ?.map((e) => Dish.fromJson(e))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'section_title': title,
      'items': items.map((e) => e.toJson()).toList(),
    };
  }
}

class MenuResult {
  final String? restaurantName;
  final String? currency; // Global currency for the menu
  final List<MenuSection> sections;
  final String? timestamp; // For history

  MenuResult({
    this.restaurantName,
    this.currency,
    required this.sections,
    this.timestamp,
  });

  factory MenuResult.fromJson(Map<String, dynamic> json) {
    return MenuResult(
      restaurantName: json['restaurant_name'],
      currency: json['currency'],
      sections: (json['sections'] as List<dynamic>?)
              ?.map((e) => MenuSection.fromJson(e))
              .toList() ??
          [],
      timestamp: json['timestamp'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'restaurant_name': restaurantName,
      'currency': currency,
      'sections': sections.map((e) => e.toJson()).toList(),
      'timestamp': timestamp,
    };
  }
}
