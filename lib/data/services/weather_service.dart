import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:e_haikals/data/models/weather_news_social_models.dart';

class WeatherService {
  WeatherService({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;

  Future<WeatherData> fetchWeather({
    required String cityName,
    double latitude = -3.6667,
    double longitude = 103.7500,
  }) async {
    final uri = Uri.parse('https://api.open-meteo.com/v1/forecast').replace(
      queryParameters: {
        'latitude': latitude.toString(),
        'longitude': longitude.toString(),
        'current': 'temperature_2m,relative_humidity_2m,apparent_temperature,is_day,weather_code,wind_speed_10m',
        'hourly': 'temperature_2m,weather_code',
        'forecast_days': '1',
        'timezone': 'auto',
      },
    );

    final res = await _client.get(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception('Cuaca error (${res.statusCode})');
    }

    final json = jsonDecode(res.body) as Map<String, dynamic>;
    final current = json['current'] as Map<String, dynamic>? ?? const {};
    final hourly = json['hourly'] as Map<String, dynamic>? ?? const {};

    final times = (hourly['time'] as List<dynamic>? ?? const []).cast<String>();
    final temps = (hourly['temperature_2m'] as List<dynamic>? ?? const []);
    final codes = (hourly['weather_code'] as List<dynamic>? ?? const []);

    final nowHour = DateTime.now().hour;
    final points = <WeatherHourPoint>[];
    for (var i = 0; i < times.length && points.length < 8; i++) {
      final dt = DateTime.tryParse(times[i]);
      if (dt != null && dt.hour >= nowHour) {
        points.add(
          WeatherHourPoint(
            hourLabel: '${dt.hour.toString().padLeft(2, '0')}:00',
            tempC: (temps[i] as num?)?.toDouble() ?? 0.0,
            weatherCode: (codes[i] as num?)?.toInt() ?? 0,
          ),
        );
      }
    }

    final code = (current['weather_code'] as num?)?.toInt() ?? 0;
    return WeatherData(
      cityName: cityName,
      temperatureC: (current['temperature_2m'] as num?)?.toDouble() ?? 28.0,
      apparentTempC: (current['apparent_temperature'] as num?)?.toDouble() ?? 30.0,
      weatherCode: code,
      conditionLabel: describeWmoCode(code),
      humidity: (current['relative_humidity_2m'] as num?)?.toInt() ?? 75,
      windKmh: (current['wind_speed_10m'] as num?)?.toDouble() ?? 5.0,
      isDay: (current['is_day'] as num?)?.toInt() == 1,
      hourly: points,
    );
  }

  Future<({String name, double lat, double lon})?> searchCity(String query) async {
    final uri = Uri.parse('https://geocoding-api.open-meteo.com/v1/search').replace(
      queryParameters: {'name': query.trim(), 'count': '1', 'language': 'id'},
    );
    final res = await _client.get(uri).timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) return null;
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    final results = json['results'] as List<dynamic>?;
    if (results == null || results.isEmpty) return null;
    final first = results.first as Map<String, dynamic>;
    return (
      name: first['name']?.toString() ?? query,
      lat: (first['latitude'] as num).toDouble(),
      lon: (first['longitude'] as num).toDouble(),
    );
  }

  static String describeWmoCode(int code) {
    if (code == 0) return 'Cerah';
    if (code <= 2) return 'Cerah Berawan';
    if (code == 3) return 'Mendung';
    if (code <= 48) return 'Berkabut';
    if (code <= 57) return 'Gerimis';
    if (code <= 67) return 'Hujan';
    if (code <= 77) return 'Salju';
    if (code <= 82) return 'Hujan Deras';
    if (code >= 95) return 'Badai Petir';
    return 'Berawan';
  }
}
