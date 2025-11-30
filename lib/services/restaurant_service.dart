import 'dart:convert';
import 'package:http/http.dart' as http;
import 'storage_service.dart';

class Restaurant {
  final String title;
  final String? address;
  final double? rating;
  final int? reviews;
  final String? price; // e.g. $$, $$$
  final String? type;
  final String? thumbnail;
  final String? placeId;
  final String? gpsCoordinates; // "lat,long"
  final double? distance; // Calculated distance if needed, or from API

  Restaurant({
    required this.title,
    this.address,
    this.rating,
    this.reviews,
    this.price,
    this.type,
    this.thumbnail,
    this.placeId,
    this.gpsCoordinates,
    this.distance,
  });

  factory Restaurant.fromJson(Map<String, dynamic> json) {
    String? gps;
    if (json['gps_coordinates'] != null) {
      gps = "${json['gps_coordinates']['latitude']},${json['gps_coordinates']['longitude']}";
    }

    return Restaurant(
      title: json['title'] ?? 'Unknown',
      address: json['address'],
      rating: (json['rating'] as num?)?.toDouble(),
      reviews: json['reviews'],
      price: json['price'],
      type: json['type'],
      thumbnail: json['thumbnail'],
      placeId: json['place_id'],
      gpsCoordinates: gps,
    );
  }
}

class PopularTimePoint {
  final int hour; // 0-23
  final int busy; // 0-100

  PopularTimePoint({required this.hour, required this.busy});

  factory PopularTimePoint.fromJson(Map<String, dynamic> json) {
    // "hour_of_day": 6, "occupation_percent": 0  <-- format might vary
    // serpapi often returns list of hours. Let's assume structure based on user query or standard google maps structure
    // "popular_times": {"graph_results": {"Monday": [{"offset": 6, "busy": 0, "label": "6 AM"}...]}}
    
    // Usually from SerpApi google_maps place:
    // "graph_results": { "Monday": [ { "time": "6 AM", "busy": 0, ... } ] }
    // Note: "time" might be formatted string. "offset" might be int hour.
    
    // Let's use 'offset' if available as hour, or parse 'time'
    int h = 0;
    if (json['offset'] != null) {
      h = json['offset'];
    } else if (json['time'] != null) {
        // Try to parse "6 AM" -> 6
        final timeStr = json['time'].toString().replaceAll(RegExp(r'[^\w\s]'), ''); // Remove potential weird chars
        if (timeStr.contains('AM')) {
            h = int.tryParse(timeStr.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
            if (h == 12) h = 0;
        } else if (timeStr.contains('PM')) {
            h = int.tryParse(timeStr.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
            if (h != 12) h += 12;
        }
    }
    
    int b = 0;
    if (json['busyness_score'] != null) {
        b = json['busyness_score'];
    } else if (json['busy'] != null) {
      b = json['busy'];
    }
    return PopularTimePoint(hour: h, busy: b);
  }
}

class RestaurantDetail {
  final String title;
  final String? address;
  final String? phone;
  final String? website;
  final List<String> hours;
  final String? description;
  final List<String> photos;
  
  // New fields
  final double? rating;
  final int? reviews;
  final String? type;
  final List<String> serviceOptions;
  final Map<String, List<PopularTimePoint>> popularTimes; // Day -> List of points

  RestaurantDetail({
    required this.title,
    this.address,
    this.phone,
    this.website,
    required this.hours,
    this.description,
    required this.photos,
    this.rating,
    this.reviews,
    this.type,
    required this.serviceOptions,
    required this.popularTimes,
  });

  factory RestaurantDetail.fromJson(Map<String, dynamic> json) {
    final placeInfo = json['place_results'] ?? {};
    
    List<String> openingHours = [];
    if (placeInfo['hours'] != null) {
        if (placeInfo['hours'] is List) {
            var hoursList = placeInfo['hours'] as List;
            for (var item in hoursList) {
                if (item is String) {
                    openingHours.add(item);
                } else if (item is Map) {
                    item.forEach((key, value) {
                        openingHours.add("$key: $value");
                    });
                }
            }
        } else if (placeInfo['hours'] is Map) {
             var hoursMap = placeInfo['hours'] as Map;
             hoursMap.forEach((key, value) {
                openingHours.add("$key: $value");
             });
        }
    }

    List<String> photoUrls = [];
    if (placeInfo['photos'] != null && placeInfo['photos'] is List) {
        var photosList = placeInfo['photos'] as List;
        for (var item in photosList) {
            if (item is Map) {
                if (item['image'] != null) {
                    photoUrls.add(item['image']);
                } else if (item['thumbnail'] != null) {
                    photoUrls.add(item['thumbnail']);
                } else if (item['link'] != null) {
                    photoUrls.add(item['link']);
                }
            } else if (item is String) {
                photoUrls.add(item);
            }
        }
    } else if (placeInfo['photos_urls'] != null && placeInfo['photos_urls'] is List) {
       var list = placeInfo['photos_urls'] as List;
       for (var item in list) {
           if (item is String) {
               photoUrls.add(item);
           }
       }
    }
    
    // Service Options
    List<String> options = [];
    if (placeInfo['service_options'] != null) {
      var so = placeInfo['service_options'];
      if (so is Map) {
        // e.g. {"dine_in": true, "takeout": true}
        so.forEach((k, v) {
          if (v == true) options.add(k.toString().replaceAll('_', ' '));
        });
      } else if (so is List) {
        for (var item in so) {
          if (item is String) options.add(item);
        }
      }
    }
    
    // Popular Times
    Map<String, List<PopularTimePoint>> popTimes = {};
    if (placeInfo['popular_times'] != null && placeInfo['popular_times']['graph_results'] != null) {
      var graph = placeInfo['popular_times']['graph_results'];
      if (graph is Map) {
        graph.forEach((day, data) {
          if (data is List) {
            List<PopularTimePoint> points = [];
            for (var p in data) {
              if (p is Map<String, dynamic>) {
                  points.add(PopularTimePoint.fromJson(p));
              }
            }
            popTimes[day] = points;
          }
        });
      } else if (graph is List) {
          // Sometime it's a list of maps where keys are day names? Rare but safer to ignore or log.
      }
    }

    // Helper to safely get string
    String? safeString(dynamic val) {
      if (val == null) return null;
      if (val is String) return val;
      if (val is List) return val.join(', ');
      return val.toString();
    }

    return RestaurantDetail(
      title: safeString(placeInfo['title']) ?? '',
      address: safeString(placeInfo['address']),
      phone: safeString(placeInfo['phone']),
      website: safeString(placeInfo['website']),
      hours: openingHours,
      description: safeString(placeInfo['description']),
      photos: photoUrls,
      rating: (placeInfo['rating'] as num?)?.toDouble(),
      reviews: placeInfo['reviews'],
      type: safeString(placeInfo['type']),
      serviceOptions: options,
      popularTimes: popTimes,
    );
  }
}

class RestaurantService {
  final StorageService _storageService = StorageService();
  static const String _baseUrl = 'https://serpapi.com/search.json';

  Future<List<Restaurant>> searchNearbyRestaurants(double lat, double long, {String query = 'restaurants'}) async {
    final apiKey = await _storageService.getGoogleSearchApiKey();
    
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('API Key not found');
    }

    // Using google_maps engine for better photos
    final uri = Uri.parse(_baseUrl).replace(queryParameters: {
      'engine': 'google_maps',
      'q': query,
      'll': '@$lat,$long,15z', // 15z is zoom level
      'type': 'search',
      'api_key': apiKey,
      'hl': 'zh-cn', // Optional: localization
      'gl': 'cn',    // Optional: region
    });

    try {
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        if (data['error'] != null) {
          throw Exception(data['error']);
        }

        if (data['local_results'] != null) {
          final List<dynamic> results = data['local_results'];
          return results.map((e) => Restaurant.fromJson(e)).toList();
        }
        return [];
      } else {
        throw Exception('Failed to load restaurants: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching restaurants: $e');
      rethrow;
    }
  }

  Future<RestaurantDetail> getRestaurantDetails(String placeId) async {
    final apiKey = await _storageService.getGoogleSearchApiKey();
     if (apiKey == null || apiKey.isEmpty) {
      throw Exception('API Key not found');
    }

    final uri = Uri.parse(_baseUrl).replace(queryParameters: {
      'engine': 'google_maps',
      'type': 'place',
      'place_id': placeId,
      'api_key': apiKey,
      'hl': 'zh-cn', 
      'gl': 'cn', 
    });

    try {
      final response = await http.get(uri);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['error'] != null) {
          throw Exception(data['error']);
        }
        return RestaurantDetail.fromJson(data);
      } else {
        throw Exception('Failed to load restaurant details: ${response.statusCode}');
      }
    } catch (e) {
       print('Error fetching restaurant details: $e');
       rethrow;
    }
  }
}
