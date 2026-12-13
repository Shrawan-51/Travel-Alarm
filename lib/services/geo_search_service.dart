import 'dart:convert';
import 'package:http/http.dart' as http;

class SearchResult {
  final String displayName;
  final String shortName;
  final double latitude;
  final double longitude;

  SearchResult({
    required this.displayName,
    required this.shortName,
    required this.latitude,
    required this.longitude,
  });

  factory SearchResult.fromNominatim(Map<String, dynamic> json) {
    final display = json['display_name'] as String? ?? '';
    final short = display.split(',').first.trim();
    return SearchResult(
      displayName: display,
      shortName: short,
      latitude: double.parse(json['lat'] as String),
      longitude: double.parse(json['lon'] as String),
    );
  }
}

class GeoSearchService {
  static const String _nominatimBase =
      'https://nominatim.openstreetmap.org/search';

  static Future<List<SearchResult>> search(String query) async {
    if (query.trim().isEmpty) return [];

    try {
      final uri = Uri.parse(
        '$_nominatimBase?q=${Uri.encodeComponent(query)}&format=json&limit=8&addressdetails=0',
      );

      final response = await http.get(
        uri,
        headers: {'User-Agent': 'TravelAlarmApp/1.0'},
      ).timeout(const Duration(seconds: 8));

      if (response.statusCode != 200) return [];

      final List<dynamic> data = jsonDecode(response.body) as List<dynamic>;
      return data
          .map((e) =>
              SearchResult.fromNominatim(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }
}