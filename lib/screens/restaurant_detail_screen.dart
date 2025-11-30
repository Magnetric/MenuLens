import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../services/restaurant_service.dart';
import '../services/translation_service.dart';
import '../services/web_scraper_service.dart';
import '../services/llm_service.dart';
import 'home_screen.dart';

class RestaurantDetailScreen extends StatefulWidget {
  final String placeId;
  final String uiLanguage;
  final String? initialTitle;

  const RestaurantDetailScreen({
    super.key, 
    required this.placeId, 
    required this.uiLanguage,
    this.initialTitle,
  });

  @override
  State<RestaurantDetailScreen> createState() => _RestaurantDetailScreenState();
}

class _RestaurantDetailScreenState extends State<RestaurantDetailScreen> {
  final _restaurantService = RestaurantService();
  final _webScraperService = WebScraperService();
  final _llmService = LLMService();
  
  bool _isLoading = true;
  bool _isAnalyzingWebsite = false;
  String? _error;
  RestaurantDetail? _detail;

  @override
  void initState() {
    super.initState();
    _fetchDetails();
  }

  Future<void> _fetchDetails() async {
    try {
      final detail = await _restaurantService.getRestaurantDetails(widget.placeId);
      if (mounted) {
        setState(() {
          _detail = detail;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _launchUrl(String urlString) async {
    final Uri url = Uri.parse(urlString);
    if (!await launchUrl(url)) {
      if (mounted) {
         ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not launch $urlString')),
        );
      }
    }
  }

  Future<void> _analyzeWebsiteMenu() async {
    if (_detail?.website == null) return;

    setState(() {
      _isAnalyzingWebsite = true;
    });

    try {
      // 1. Scrape text
      final content = await _webScraperService.fetchWebsiteContent(_detail!.website!);
      
      // 2. Analyze with LLM
      final menuResult = await _llmService.analyzeWebsiteMenu(content);

      if (mounted) {
        // Navigate to HomeScreen to display results (reusing existing menu viewer)
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => HomeScreen(
              menuResult: menuResult,
              imagePaths: null, // No image for website analysis
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error analyzing website: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isAnalyzingWebsite = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    String t(String key) => TranslationService.get(key, widget.uiLanguage);
    
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _detail?.title ?? widget.initialTitle ?? t('restaurant_details'),
          style: const TextStyle(color: Colors.black, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: _buildBody(t),
    );
  }

  Widget _buildBody(String Function(String) t) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: Colors.orange));
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 48),
            const SizedBox(height: 16),
            Text(_error!),
            TextButton(
              onPressed: _fetchDetails,
              child: Text(t('retry') == 'retry' ? 'Retry' : t('retry')), 
            )
          ],
        ),
      );
    }

    if (_detail == null) return const SizedBox();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Photos Carousel
          if (_detail!.photos.isNotEmpty)
            SizedBox(
              height: 250,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _detail!.photos.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: EdgeInsets.only(
                      left: index == 0 ? 16 : 8,
                      right: index == _detail!.photos.length - 1 ? 16 : 0
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: CachedNetworkImage(
                        imageUrl: _detail!.photos[index],
                        height: 250,
                        width: 300,
                        fit: BoxFit.cover,
                        placeholder: (c, u) => Container(color: Colors.grey[200]),
                        errorWidget: (c, u, e) => const Icon(Icons.broken_image),
                      ),
                    ),
                  );
                },
              ),
            ),
          
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 2. Basic Info (Title, Address, Rating, Type)
                Text(
                  _detail!.title,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (_detail!.rating != null) ...[
                      const Icon(Icons.star, size: 18, color: Colors.amber),
                      const SizedBox(width: 4),
                      Text(
                        _detail!.rating!.toString(),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        "(${_detail!.reviews ?? 0})",
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                      const SizedBox(width: 12),
                    ],
                    if (_detail!.type != null)
                      Expanded(
                        child: Text(
                          _detail!.type!,
                          style: TextStyle(color: Colors.grey[600], fontStyle: FontStyle.italic),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                ),
                if (_detail!.address != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.location_on, size: 16, color: Colors.grey),
                      const SizedBox(width: 4),
                      Expanded(child: Text(_detail!.address!, style: const TextStyle(color: Colors.grey))),
                    ],
                  ),
                ],

                // 3. Service Options
                if (_detail!.serviceOptions.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _detail!.serviceOptions.map((option) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.orange.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.check, size: 14, color: Colors.deepOrange),
                            const SizedBox(width: 4),
                            Text(
                              option,
                              style: const TextStyle(color: Colors.deepOrange, fontSize: 12),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ],
                
                const Divider(height: 32),

                // 4. Actions
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    if (_detail!.website != null) ...[
                      _buildActionButton(
                        icon: Icons.language,
                        label: "Website", 
                        onTap: () => _launchUrl(_detail!.website!),
                      ),
                      _buildActionButton(
                        icon: Icons.restaurant_menu,
                        label: t('view_website_menu'),
                        onTap: _analyzeWebsiteMenu,
                        isLoading: _isAnalyzingWebsite,
                      ),
                    ],
                    if (_detail!.phone != null)
                      _buildActionButton(
                        icon: Icons.phone,
                        label: "Call", 
                        onTap: () => _launchUrl("tel:${_detail!.phone}"),
                      ),
                  ],
                ),

                const Divider(height: 32),

                // 5. Popular Times Graph
                if (_detail!.popularTimes.isNotEmpty) ...[
                  Text(
                    "Popular Times", // TODO: Translation
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  _buildPopularTimesGraph(_detail!.popularTimes),
                  const SizedBox(height: 24),
                ],

                // 6. Hours
                if (_detail!.hours.isNotEmpty) ...[
                  Text(
                    "Opening Hours", // TODO: Translation
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  ..._detail!.hours.map((hourString) {
                    final days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
                    final todayName = days[DateTime.now().weekday - 1]; 
                    final daysZh = ['星期一', '星期二', '星期三', '星期四', '星期五', '星期六', '星期日'];
                    final todayNameZh = daysZh[DateTime.now().weekday - 1];

                    final isToday = hourString.contains(todayName) || hourString.contains(todayNameZh);

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        hourString,
                        style: TextStyle(
                          color: isToday ? Colors.deepOrange : Colors.black87,
                          fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    );
                  }).toList(),
                ]
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon, 
    required String label, 
    required VoidCallback onTap,
    bool isLoading = false,
  }) {
    return InkWell(
      onTap: isLoading ? null : onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          children: [
            if (isLoading)
              const SizedBox(
                width: 24, 
                height: 24, 
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.deepOrange)
              )
            else
              Icon(icon, color: Colors.deepOrange),
            const SizedBox(height: 4),
            Text(
              label, 
              style: TextStyle(
                color: isLoading ? Colors.grey : Colors.deepOrange,
                fontSize: 12 // consistent font size
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPopularTimesGraph(Map<String, List<PopularTimePoint>> popularTimes) {
    // Determine which day to show. Default to today.
    // Keys in SerpApi might be "Monday", "Mo", "星期一" depending on language params.
    // We asked for zh-cn, so keys might be Chinese. Let's try to match.
    
    // Standard keys often: "Mo", "Tu", "We", "Th", "Fr", "Sa", "Su" or full English names
    // If we can't find today, just show the first one available or "Monday".
    
    final daysOfWeek = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    final currentDayIndex = DateTime.now().weekday - 1; // 0=Monday
    
    // Try to find data for today
    // Since we don't know exact keys returned (Mo vs Monday vs 星期一), let's check keys
    // Assuming standard English keys or substrings
    
    List<PopularTimePoint>? todayData;
    String todayLabel = "Today";

    // Heuristic to find today's data
    for (var key in popularTimes.keys) {
      // Check for full name or short name or Chinese name
      if (key.toLowerCase().contains(daysOfWeek[currentDayIndex].toLowerCase()) ||
          key.contains(["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"][currentDayIndex]) ||
          key.contains(["一", "二", "三", "四", "五", "六", "日"][currentDayIndex])) {
        todayData = popularTimes[key];
        todayLabel = key;
        break;
      }
    }

    // If no match for today, fallback to first available
    if (todayData == null && popularTimes.isNotEmpty) {
      todayData = popularTimes.values.first;
      todayLabel = popularTimes.keys.first;
    }

    if (todayData == null || todayData.isEmpty) {
      return const SizedBox();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(todayLabel, style: const TextStyle(color: Colors.grey, fontSize: 14)),
        const SizedBox(height: 8),
        SizedBox(
          height: 100,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: todayData.map((point) {
              // Normalize hour 0-23.
              // Filter or grouping? usually data is hourly.
              // We only have space for maybe 12-15 bars comfortably or we can make it scrollable.
              // Let's render all with thin bars.
              return Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      height: (point.busy * 0.8).toDouble().clamp(2.0, 80.0), // Scale height
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      decoration: BoxDecoration(
                        color: Colors.deepOrange.withValues(alpha: point.busy / 100.0 + 0.2), // Opacity based on busy-ness
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    if (point.hour % 6 == 0) // Show label every 6 hours
                      Text(
                        "${point.hour}",
                        style: const TextStyle(fontSize: 8, color: Colors.grey),
                      )
                    else
                      const SizedBox(height: 10), // placeholder for alignment
                  ],
                ),
              );
            }).toList(),
          ),
        ),
        const Center(
          child: Text("0h           6h           12h          18h          24h", 
            style: TextStyle(fontSize: 10, color: Colors.grey)
          )
        )
      ],
    );
  }
}
