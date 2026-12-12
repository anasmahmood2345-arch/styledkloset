
import 'dart:convert';

import 'package:http/http.dart' as http;

class WeatherService {
  // Local FastAPI backend.
  // This address works when running Flutter Web in Chrome
  // on the same computer as the backend.
  static const String baseUrl = 'http://127.0.0.1:8000';

  static Future<Map<String, dynamic>> fetchWeather({
    required double latitude,
    required double longitude,
  }) async {
    final uri = Uri.parse('$baseUrl/weather/').replace(
      queryParameters: {
        'latitude': latitude.toString(),
        'longitude': longitude.toString(),
      },
    );

    try {
      final response = await http
          .get(uri)
          .timeout(const Duration(seconds: 20));

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }

      throw Exception(
        'Weather request failed: ${response.statusCode} '
        '${response.body}',
      );
    } catch (error) {
      throw Exception('Unable to fetch weather: $error');
    }
  }
}
