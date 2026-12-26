import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:e_haikals/data/models/device_stats_models.dart';
import 'package:e_haikals/data/models/remote_config_model.dart';
import 'package:e_haikals/data/models/weather_news_social_models.dart';
import 'package:e_haikals/data/models/web_monitor_models.dart';

class BackendApiService {
  BackendApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const String baseUrl = 'https://be.haikaldev.my.id/api';
  static const String appSyncKey = String.fromEnvironment('APP_SYNC_KEY');

  Map<String, String> _headers() => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (appSyncKey.isNotEmpty) 'X-App-Key': appSyncKey,
      };

  Future<bool> checkHealth() async {
    final res = await _client
        .get(Uri.parse('$baseUrl/health'), headers: _headers())
        .timeout(const Duration(seconds: 6));
    return res.statusCode == 200;
  }

  Future<RemoteAppConfig> fetchRemoteConfig() async {
    final res = await _client
        .get(Uri.parse('$baseUrl/ehaikal/config'), headers: _headers())
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) {
      throw Exception('Config error (${res.statusCode})');
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final data = decoded['data'] as Map<String, dynamic>? ?? const {};
    return RemoteAppConfig.fromJson(data);
  }

  Future<void> pushDeviceAppsCatalog(List<InstalledAppInfo> apps) async {
    final body = {
      'apps': apps
          .map((a) => {'packageName': a.packageName, 'appName': a.appName})
          .toList(),
    };
    await _client
        .post(
          Uri.parse('$baseUrl/ehaikal/device-apps'),
          headers: _headers(),
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 8));
  }

  Future<Map<String, dynamic>> syncAll(Map<String, dynamic> payload) async {
    final res = await _client
        .post(
          Uri.parse('$baseUrl/ehaikal/sync'),
          headers: _headers(),
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 12));

    if (res.statusCode != 200) {
      throw Exception('Sync gagal (${res.statusCode})');
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    return decoded['data'] as Map<String, dynamic>? ?? const {};
  }

  Future<WebsiteMonitorData> fetchMonitorStatus() async {
    final res = await _client
        .get(Uri.parse('$baseUrl/monitor/status'), headers: _headers())
        .timeout(const Duration(seconds: 10));

    if (res.statusCode != 200) {
      throw Exception('Monitor status error (${res.statusCode})');
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    return WebsiteMonitorData.fromJson(decoded);
  }

  Future<Map<String, SocialStat>> fetchSocialStats({
    required String tiktok,
    required String instagram,
    required String youtube,
    bool refresh = false,
  }) async {
    final uri = Uri.parse('$baseUrl/social/stats').replace(
      queryParameters: {
        'tiktok': tiktok,
        'instagram': instagram,
        'youtube': youtube,
        if (refresh) 'refresh': '1',
      },
    );
    final res = await _client
        .get(uri, headers: _headers())
        .timeout(const Duration(seconds: 12));

    if (res.statusCode != 200) {
      throw Exception('Social stats error (${res.statusCode})');
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final rawData = decoded['data'] as Map<String, dynamic>? ?? const {};
    return rawData.map(
      (k, v) => MapEntry(k, SocialStat.fromJson(v as Map<String, dynamic>)),
    );
  }

  Future<List<NewsArticle>> fetchNews({
    String category = 'Semua',
    bool refresh = false,
  }) async {
    final uri = Uri.parse('$baseUrl/news').replace(
      queryParameters: {
        if (category.isNotEmpty && category != 'Semua') 'category': category,
        if (refresh) 'refresh': '1',
      },
    );
    final res = await _client
        .get(uri, headers: _headers())
        .timeout(const Duration(seconds: 12));

    if (res.statusCode != 200) {
      throw Exception('News error (${res.statusCode})');
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final raw = decoded['data'] as List<dynamic>? ?? const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(NewsArticle.fromJson)
        .toList();
  }
}
