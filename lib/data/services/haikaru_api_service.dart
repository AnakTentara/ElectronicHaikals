import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:e_haikals/data/models/haikaru_models.dart';
import 'package:e_haikals/data/services/backend_api_service.dart';

class HaikaruApiService {
  HaikaruApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const String _base = '${BackendApiService.baseUrl}/haikaru';

  Map<String, String> _headers() => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (BackendApiService.appSyncKey.isNotEmpty)
          'X-App-Key': BackendApiService.appSyncKey,
      };

  Future<List<HaikaruSession>> loadSessions() async {
    final res = await _client
        .get(Uri.parse('$_base/sessions'), headers: _headers())
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception('Gagal memuat sesi Haikaru (${res.statusCode})');
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    return (decoded['data'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(HaikaruSession.fromJson)
        .toList();
  }

  Future<HaikaruSession> createSession({String channel = 'mobile'}) async {
    final res = await _client
        .post(
          Uri.parse('$_base/sessions'),
          headers: _headers(),
          body: jsonEncode({'channel': channel, 'title': 'Sesi Haikaru'}),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception('Gagal membuat sesi Haikaru');
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    return HaikaruSession.fromJson(
        decoded['data'] as Map<String, dynamic>? ?? const {});
  }

  Future<List<HaikaruMessage>> loadMessages(String sessionId) async {
    final res = await _client
        .get(Uri.parse('$_base/sessions/$sessionId/messages'),
            headers: _headers())
        .timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) {
      throw Exception('Gagal memuat memori Haikaru');
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    return (decoded['messages'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(HaikaruMessage.fromServer)
        .toList();
  }

  Future<Map<String, dynamic>> sendMessage({
    String? sessionId,
    required String message,
    String source = 'text',
    String channel = 'mobile',
    Map<String, dynamic>? deviceContext,
  }) async {
    final res = await _client
        .post(
          Uri.parse('$_base/chat'),
          headers: _headers(),
          body: jsonEncode({
            if (sessionId != null && sessionId.isNotEmpty)
              'sessionId': sessionId,
            'message': message,
            'source': source,
            'channel': channel,
            if (deviceContext != null) 'deviceContext': deviceContext,
          }),
        )
        .timeout(const Duration(seconds: 75));
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode != 200) {
      throw Exception(
          decoded['message']?.toString() ?? 'Haikaru gagal merespons');
    }
    return decoded;
  }

  void dispose() => _client.close();
}
