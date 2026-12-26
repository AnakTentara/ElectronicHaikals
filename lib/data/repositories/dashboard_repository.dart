import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:e_haikals/data/models/device_stats_models.dart';
import 'package:e_haikals/data/models/remote_config_model.dart';
import 'package:e_haikals/data/models/weather_news_social_models.dart';
import 'package:e_haikals/data/models/web_monitor_models.dart';
import 'package:e_haikals/data/services/backend_api_service.dart';
import 'package:e_haikals/data/services/weather_service.dart';

class DashboardRepository {
  DashboardRepository({
    required BackendApiService api,
    required WeatherService weatherService,
  })  : _api = api,
        _weatherService = weatherService;

  final BackendApiService _api;
  final WeatherService _weatherService;

  static const _kTiktok = 'social_tiktok';
  static const _kInstagram = 'social_instagram';
  static const _kYoutube = 'social_youtube';
  static const _kWeatherCity = 'weather_city';
  static const _kWeatherLat = 'weather_lat';
  static const _kWeatherLon = 'weather_lon';
  static const _kFavoriteApps = 'favorite_app_packages';
  static const _kSpotifyClientId = 'spotify_client_id';
  static const _kThemeDark = 'app_theme_dark';
  static const _kSocialCache = 'last_social_snapshot_v1';
  static const _kWeatherCache = 'last_weather_snapshot_v1';
  static const _kNewsEditionDate = 'last_news_edition_wib_v1';

  Future<RemoteAppConfig> syncRemoteConfig() async {
    try {
      final remote = await _api.fetchRemoteConfig();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kWeatherCity, remote.weatherCity);
      await prefs.setDouble(_kWeatherLat, remote.weatherLat);
      await prefs.setDouble(_kWeatherLon, remote.weatherLon);
      await prefs.setString(_kTiktok, remote.socialTiktok);
      await prefs.setString(_kInstagram, remote.socialInstagram);
      await prefs.setString(_kYoutube, remote.socialYoutube);
      await prefs.setString(_kSpotifyClientId, remote.spotifyClientId);
      await prefs.setStringList(_kFavoriteApps, remote.favoriteApps);
      await prefs.setBool(_kThemeDark, remote.appThemeDark);
      return remote;
    } catch (_) {
      return getCachedRemoteConfig();
    }
  }

  Future<RemoteAppConfig> getCachedRemoteConfig() async {
    final prefs = await SharedPreferences.getInstance();
    return RemoteAppConfig(
      weatherCity: prefs.getString(_kWeatherCity) ?? 'Muara Enim',
      weatherLat: prefs.getDouble(_kWeatherLat) ?? -3.6667,
      weatherLon: prefs.getDouble(_kWeatherLon) ?? 103.7500,
      socialTiktok: prefs.getString(_kTiktok) ?? '@shakaru25',
      socialInstagram: prefs.getString(_kInstagram) ?? '@haikal_mabrur',
      socialYoutube: prefs.getString(_kYoutube) ?? '@AnakTentaraIDN',
      spotifyClientId: prefs.getString(_kSpotifyClientId) ?? '',
      favoriteApps: prefs.getStringList(_kFavoriteApps) ??
          const [
            'com.spotify.music',
            'com.whatsapp',
            'com.instagram.android',
            'com.google.android.youtube',
            'com.zhiliaoapp.musically',
          ],
      appThemeDark: prefs.getBool(_kThemeDark) ?? false,
    );
  }

  Future<void> uploadDeviceAppsCatalog(List<InstalledAppInfo> apps) async {
    if (apps.isEmpty) return;
    try {
      await _api.pushDeviceAppsCatalog(apps);
    } catch (_) {
      // Non-critical background sync
    }
  }

  Future<({String tiktok, String instagram, String youtube})> getSocialHandles() async {
    final cfg = await getCachedRemoteConfig();
    return (
      tiktok: cfg.socialTiktok,
      instagram: cfg.socialInstagram,
      youtube: cfg.socialYoutube,
    );
  }

  Future<Map<String, SocialStat>> getCachedSocialStats() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kSocialCache);
      if (raw == null || raw.isEmpty) return const {};
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map(
        (k, v) => MapEntry(
          k,
          SocialStat.fromJson(v as Map<String, dynamic>, isOffline: true),
        ),
      );
    } catch (_) {
      return const {};
    }
  }

  Future<void> saveSocialStatsCache(Map<String, SocialStat> stats) async {
    if (stats.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final map = stats.map((k, v) => MapEntry(k, v.toJson()));
      await prefs.setString(_kSocialCache, jsonEncode(map));
    } catch (_) {}
  }

  Future<Map<String, SocialStat>> getSocialStats({bool refresh = false}) async {
    final handles = await getSocialHandles();
    final live = await _api.fetchSocialStats(
      tiktok: handles.tiktok,
      instagram: handles.instagram,
      youtube: handles.youtube,
      refresh: refresh,
    );
    await saveSocialStatsCache(live);
    return live;
  }

  Future<WeatherData?> getCachedWeather() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kWeatherCache);
      if (raw == null || raw.isEmpty) return null;
      return WeatherData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<WeatherData> getWeather() async {
    final cfg = await getCachedRemoteConfig();
    final fresh = await _weatherService.fetchWeather(
      cityName: cfg.weatherCity,
      latitude: cfg.weatherLat,
      longitude: cfg.weatherLon,
    );
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kWeatherCache, jsonEncode(fresh.toJson()));
    } catch (_) {}
    return fresh;
  }

  Future<String?> getLastNewsEditionDate() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kNewsEditionDate);
  }

  Future<void> saveLastNewsEditionDate(String editionDate) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kNewsEditionDate, editionDate);
  }

  Future<List<NewsArticle>> getNews({String category = 'Semua', bool refresh = false}) {
    return _api.fetchNews(category: category, refresh: refresh);
  }

  Future<WebsiteMonitorData> getWebsiteMonitor() => _api.fetchMonitorStatus();

  Future<List<String>> getFavoriteAppPackages() async {
    final cfg = await getCachedRemoteConfig();
    return cfg.favoriteApps;
  }

  Future<void> saveFavoriteAppPackages(List<String> packages) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kFavoriteApps, packages);
  }
}
