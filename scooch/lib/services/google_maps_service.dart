import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/constants.dart';

class PlaceSuggestion {
  final String placeId;
  final String mainText;
  final String secondaryText;
  final String fullText;

  const PlaceSuggestion({
    required this.placeId,
    required this.mainText,
    required this.secondaryText,
    required this.fullText,
  });
}

class GoogleMapsService {
  static const String _baseUrl = 'https://maps.googleapis.com/maps/api';

  // Uses Nominatim (OpenStreetMap) — free, no API key, SA-restricted
  static Future<List<PlaceSuggestion>> getPlaceSuggestions(String input) async {
    if (input.trim().length < 2) return [];

    final url = Uri.parse(
      'https://nominatim.openstreetmap.org/search'
      '?q=${Uri.encodeComponent(input)}'
      '&countrycodes=za'
      '&format=json'
      '&addressdetails=1'
      '&limit=6',
    );

    try {
      final response = await http.get(url, headers: {
        'User-Agent': 'Scooch-LiftClub-App/1.0',
      }).timeout(const Duration(seconds: 6));

      if (response.statusCode != 200) return [];
      final data = jsonDecode(response.body) as List;

      return data.map((p) {
        final addr = p['address'] as Map<String, dynamic>? ?? {};
        final suburb = addr['suburb'] as String?
            ?? addr['neighbourhood'] as String?
            ?? addr['town'] as String?
            ?? addr['city_district'] as String?
            ?? addr['village'] as String?
            ?? '';
        final city = addr['city'] as String?
            ?? addr['county'] as String?
            ?? addr['state'] as String?
            ?? '';
        final mainText = suburb.isNotEmpty ? suburb : (p['display_name'] as String).split(',').first.trim();
        final secondary = [if (city.isNotEmpty) city, if (addr['state'] != null) addr['state'] as String].join(', ');

        return PlaceSuggestion(
          placeId: p['place_id'].toString(),
          mainText: mainText,
          secondaryText: secondary,
          fullText: p['display_name'] as String,
        );
      }).fold<List<PlaceSuggestion>>([], (list, s) {
        // Deduplicate by mainText
        if (!list.any((e) => e.mainText.toLowerCase() == s.mainText.toLowerCase())) {
          list.add(s);
        }
        return list;
      });
    } catch (_) {
      return [];
    }
  }

  static Future<Map<String, dynamic>> getDistance(String origin, String destination) async {
    if (AppConstants.googleMapsApiKey == 'YOUR_GOOGLE_MAPS_API_KEY_HERE') {
      throw Exception('Google Maps API key not configured. Please add your API key to constants.dart');
    }

    try {
      final url = Uri.parse(
        '$_baseUrl/distancematrix/json?origins=${Uri.encodeComponent(origin)}&destinations=${Uri.encodeComponent(destination)}&key=${AppConstants.googleMapsApiKey}',
      );

      final response = await http.get(url).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['status'] == 'OK' && data['rows'].isNotEmpty && data['rows'][0]['elements'].isNotEmpty) {
          final element = data['rows'][0]['elements'][0];

          if (element['status'] == 'OK') {
            return {
              'distance_km': (element['distance']['value'] / 1000).round(),
              'duration_minutes': (element['duration']['value'] / 60).round(),
              'distance_text': element['distance']['text'],
              'duration_text': element['duration']['text'],
            };
          }
        }
        throw Exception('No route found between locations');
      } else if (response.statusCode == 403) {
        throw Exception('Google Maps API key is invalid or not enabled for Distance Matrix API');
      } else {
        throw Exception('Failed to fetch distance: ${response.statusCode}');
      }
    } catch (e) {
      if (e.toString().contains('TimeoutException')) {
        throw Exception('Distance calculation timed out. Check your internet connection.');
      }
      throw Exception(e.toString());
    }
  }
}
