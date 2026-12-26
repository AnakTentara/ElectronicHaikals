import 'package:e_haikals/ui/core/formatters.dart';

class WeatherHourPoint {
  const WeatherHourPoint({
    required this.hourLabel,
    required this.tempC,
    required this.weatherCode,
  });

  final String hourLabel;
  final double tempC;
  final int weatherCode;

  Map<String, dynamic> toJson() => {
        'hourLabel': hourLabel,
        'tempC': tempC,
        'weatherCode': weatherCode,
      };

  factory WeatherHourPoint.fromJson(Map<String, dynamic> json) => WeatherHourPoint(
        hourLabel: json['hourLabel']?.toString() ?? '',
        tempC: (json['tempC'] as num?)?.toDouble() ?? 0,
        weatherCode: (json['weatherCode'] as num?)?.toInt() ?? 0,
      );
}

class WeatherData {
  const WeatherData({
    required this.cityName,
    required this.temperatureC,
    required this.apparentTempC,
    required this.weatherCode,
    required this.conditionLabel,
    required this.humidity,
    required this.windKmh,
    required this.isDay,
    this.hourly = const [],
  });

  final String cityName;
  final double temperatureC;
  final double apparentTempC;
  final int weatherCode;
  final String conditionLabel;
  final int humidity;
  final double windKmh;
  final bool isDay;
  final List<WeatherHourPoint> hourly;

  Map<String, dynamic> toJson() => {
        'cityName': cityName,
        'temperatureC': temperatureC,
        'apparentTempC': apparentTempC,
        'weatherCode': weatherCode,
        'conditionLabel': conditionLabel,
        'humidity': humidity,
        'windKmh': windKmh,
        'isDay': isDay,
        'hourly': hourly.map((h) => h.toJson()).toList(),
      };

  factory WeatherData.fromJson(Map<String, dynamic> json) => WeatherData(
        cityName: json['cityName']?.toString() ?? 'Muara Enim',
        temperatureC: (json['temperatureC'] as num?)?.toDouble() ?? 0,
        apparentTempC: (json['apparentTempC'] as num?)?.toDouble() ?? 0,
        weatherCode: (json['weatherCode'] as num?)?.toInt() ?? 0,
        conditionLabel: json['conditionLabel']?.toString() ?? 'Cerah',
        humidity: (json['humidity'] as num?)?.toInt() ?? 0,
        windKmh: (json['windKmh'] as num?)?.toDouble() ?? 0,
        isDay: json['isDay'] != false,
        hourly: (json['hourly'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(WeatherHourPoint.fromJson)
            .toList(),
      );
}

class NewsArticle {
  const NewsArticle({
    required this.title,
    required this.summary,
    required this.link,
    required this.source,
    required this.category,
    required this.publishedAt,
  });

  final String title;
  final String summary;
  final String link;
  final String source;
  final String category;
  final String publishedAt;

  factory NewsArticle.fromJson(Map<String, dynamic> json) {
    return NewsArticle(
      title: AppFormatters.cleanHtml(json['title']?.toString() ?? ''),
      summary: AppFormatters.cleanHtml(
        (json['summary'] ?? json['description'] ?? '').toString(),
      ),
      link: json['link']?.toString() ?? '',
      source: AppFormatters.cleanHtml(json['source']?.toString() ?? 'News'),
      category: json['category']?.toString() ?? 'Teknologi & AI',
      publishedAt: json['publishedAt']?.toString() ?? '',
    );
  }
}

class SocialStat {
  const SocialStat({
    required this.platform,
    required this.handle,
    required this.followers,
    required this.label,
    required this.source,
    required this.updatedAt,
    this.isOffline = false,
  });

  final String platform; // tiktok | instagram | youtube
  final String handle;
  final int followers;
  final String label;
  final String source;
  final String updatedAt;
  final bool isOffline;

  SocialStat copyWith({
    String? platform,
    String? handle,
    int? followers,
    String? label,
    String? source,
    String? updatedAt,
    bool? isOffline,
  }) =>
      SocialStat(
        platform: platform ?? this.platform,
        handle: handle ?? this.handle,
        followers: followers ?? this.followers,
        label: label ?? this.label,
        source: source ?? this.source,
        updatedAt: updatedAt ?? this.updatedAt,
        isOffline: isOffline ?? this.isOffline,
      );

  Map<String, dynamic> toJson() => {
        'platform': platform,
        'handle': handle,
        'followers': followers,
        'label': label,
        'source': source,
        'updatedAt': updatedAt,
      };

  factory SocialStat.fromJson(Map<String, dynamic> json, {bool isOffline = false}) {
    return SocialStat(
      platform: json['platform']?.toString() ?? '',
      handle: json['handle']?.toString() ?? '',
      followers: (json['followers'] as num?)?.toInt() ?? 0,
      label: json['label']?.toString() ?? 'Followers',
      source: json['source']?.toString() ?? 'cached',
      updatedAt: json['updatedAt']?.toString() ?? '',
      isOffline: isOffline || json['source']?.toString() == 'offline',
    );
  }
}
