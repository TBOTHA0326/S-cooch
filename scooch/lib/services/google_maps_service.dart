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

  static Future<List<PlaceSuggestion>> getPlaceSuggestions(String input) async {
    if (input.trim().length < 2) return [];
    if (AppConstants.googleMapsApiKey == 'YOUR_GOOGLE_MAPS_API_KEY_HERE') return [];

    final url = Uri.parse(
      '$_baseUrl/place/autocomplete/json'
      '?input=${Uri.encodeComponent(input)}'
      '&components=country:za'
      '&language=en'
      '&key=${AppConstants.googleMapsApiKey}',
    );

    try {
      final response = await http.get(url).timeout(const Duration(seconds: 6));
      if (response.statusCode != 200) return [];
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (data['status'] != 'OK' && data['status'] != 'ZERO_RESULTS') return [];

      final predictions = data['predictions'] as List? ?? [];
      return predictions.map((p) {
        final structured = p['structured_formatting'] as Map<String, dynamic>? ?? {};
        final mainText = structured['main_text'] as String? ?? p['description'] as String;
        final secondaryText = structured['secondary_text'] as String? ?? '';
        return PlaceSuggestion(
          placeId: p['place_id'] as String,
          mainText: mainText,
          secondaryText: secondaryText,
          fullText: p['description'] as String,
        );
      }).toList();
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
