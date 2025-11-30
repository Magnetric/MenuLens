import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../services/location_service.dart';
import '../services/restaurant_service.dart';
import '../services/translation_service.dart';
import 'restaurant_detail_screen.dart';

class RestaurantListScreen extends StatefulWidget {
  final String uiLanguage;

  const RestaurantListScreen({super.key, required this.uiLanguage});

  @override
  State<RestaurantListScreen> createState() => _RestaurantListScreenState();
}

class _RestaurantListScreenState extends State<RestaurantListScreen> {
  final _locationService = LocationService();
  final _restaurantService = RestaurantService();
  
  bool _isLoading = true;
  String? _error;
  List<Restaurant> _restaurants = [];
  Position? _currentPosition;
  String _sortBy = 'distance'; // 'distance' or 'rating'

  @override
  void initState() {
    super.initState();
    _initData();
  }

  Future<void> _initData() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      // 1. Get Location
      final position = await _locationService.getCurrentLocation();
      if (position == null) {
        throw Exception("Could not get location");
      }
      _currentPosition = position;

      // 2. Fetch Restaurants
      final restaurants = await _restaurantService.searchNearbyRestaurants(
        position.latitude, 
        position.longitude
      );

      if (mounted) {
        setState(() {
          _restaurants = restaurants;
          _isLoading = false;
        });
        _sortRestaurants();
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

  void _sortRestaurants() {
    if (_currentPosition == null) return;

    setState(() {
      if (_sortBy == 'distance') {
        // Note: SerpApi results for google_local usually come sorted by relevance/distance
        // But we can enforce local distance sorting if we have coordinates
        _restaurants.sort((a, b) {
          double distA = _calculateDistance(a);
          double distB = _calculateDistance(b);
          return distA.compareTo(distB);
        });
      } else if (_sortBy == 'rating') {
        _restaurants.sort((a, b) {
          final ratingA = a.rating ?? 0;
          final ratingB = b.rating ?? 0;
          return ratingB.compareTo(ratingA); // Descending
        });
      }
    });
  }

  double _calculateDistance(Restaurant r) {
    if (r.gpsCoordinates == null || _currentPosition == null) return double.maxFinite;
    try {
      final parts = r.gpsCoordinates!.split(',');
      final lat = double.parse(parts[0]);
      final lon = double.parse(parts[1]);
      return Geolocator.distanceBetween(
        _currentPosition!.latitude, 
        _currentPosition!.longitude, 
        lat, 
        lon
      );
    } catch (e) {
      return double.maxFinite;
    }
  }

  String _formatDistance(Restaurant r) {
    final distMeters = _calculateDistance(r);
    if (distMeters == double.maxFinite) return '';
    
    if (distMeters < 1000) {
      return '${distMeters.toStringAsFixed(0)}m';
    } else {
      return '${(distMeters / 1000).toStringAsFixed(1)}km';
    }
  }

  @override
  Widget build(BuildContext context) {
    String t(String key) => TranslationService.get(key, widget.uiLanguage);

    return Scaffold(
      appBar: AppBar(
        title: Text(t('nearby_restaurants'), style: const TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort),
            onSelected: (value) {
              setState(() {
                _sortBy = value;
              });
              _sortRestaurants();
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'distance',
                child: Text(t('sort_distance')),
              ),
              PopupMenuItem(
                value: 'rating',
                child: Text(t('sort_rating')),
              ),
            ],
          ),
        ],
      ),
      body: _buildBody(t),
    );
  }

  Widget _buildBody(String Function(String) t) {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: Colors.orange),
            const SizedBox(height: 16),
            Text(t('fetching_restaurants')),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _initData,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                child: Text(t('confirm')), // Re-use confirm or add 'retry'
              )
            ],
          ),
        ),
      );
    }

    if (_restaurants.isEmpty) {
      return const Center(child: Text("No restaurants found nearby"));
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _restaurants.length,
      separatorBuilder: (c, i) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        final restaurant = _restaurants[index];
        return _buildRestaurantCard(restaurant, t);
      },
    );
  }

  Widget _buildRestaurantCard(Restaurant restaurant, String Function(String) t) {
    return GestureDetector(
      onTap: () {
        if (restaurant.placeId != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => RestaurantDetailScreen(
                placeId: restaurant.placeId!,
                uiLanguage: widget.uiLanguage,
                initialTitle: restaurant.title,
              ),
            ),
          );
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withValues(alpha: 0.1),
              spreadRadius: 1,
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Image
            SizedBox(
              width: 100,
              child: restaurant.thumbnail != null
                  ? CachedNetworkImage(
                      imageUrl: restaurant.thumbnail!,
                      fit: BoxFit.cover,
                      errorWidget: (c, u, e) => Container(color: Colors.grey[200], child: const Icon(Icons.restaurant)),
                    )
                  : Container(
                      color: Colors.orange.withValues(alpha: 0.1),
                      child: const Icon(Icons.restaurant, color: Colors.orange),
                    ),
            ),
            
            // Content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            restaurant.title,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (_currentPosition != null)
                          Text(
                            _formatDistance(restaurant),
                            style: TextStyle(fontSize: 12, color: Colors.orange[700], fontWeight: FontWeight.bold),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.star, size: 14, color: Colors.amber),
                        const SizedBox(width: 4),
                        Text(
                          restaurant.rating?.toString() ?? "N/A",
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "(${restaurant.reviews ?? 0})",
                          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          restaurant.price ?? "",
                          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                        ),
                      ],
                    ),
                    if (restaurant.type != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        restaurant.type!,
                        style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    if (restaurant.address != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        restaurant.address!,
                        style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    if (restaurant.placeId != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        "Place ID: ${restaurant.placeId}",
                        style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }
}

