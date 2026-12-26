import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:e_haikals/data/models/device_stats_models.dart';

class SpotifyApiService {
  SpotifyApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const String redirectUri = 'ehaikal://callback';
  static const String _prefClientId = 'spotify_client_id';
  static const String _prefAccessToken = 'spotify_access_token';
  static const String _prefRefreshToken = 'spotify_refresh_token';
  static const String _prefExpiresAt = 'spotify_expires_at';
  static const String _prefVerifier = 'spotify_pkce_verifier';

  Future<String> getClientId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_prefClientId) ?? '';
  }

  Future<void> setClientId(String clientId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefClientId, clientId.trim());
  }

  Future<bool> isConnected() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_prefAccessToken) ?? '';
    return token.isNotEmpty;
  }

  Future<void> disconnect() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefAccessToken);
    await prefs.remove(_prefRefreshToken);
    await prefs.remove(_prefExpiresAt);
  }

  Future<void> startOAuthPkce(String clientId) async {
    await setClientId(clientId);
    final verifier = _randomVerifier(64);
    final digest = sha256.convert(utf8.encode(verifier));
    final challenge = base64UrlEncode(digest.bytes).replaceAll('=', '');

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefVerifier, verifier);

    final authUri = Uri.https('accounts.spotify.com', '/authorize', {
      'client_id': clientId.trim(),
      'response_type': 'code',
      'redirect_uri': redirectUri,
      'code_challenge_method': 'S256',
      'code_challenge': challenge,
      'scope': 'user-read-recently-played user-top-read user-read-currently-playing',
    });

    await launchUrl(authUri, mode: LaunchMode.externalApplication);
  }

  Future<bool> handleAuthCallback(String callbackUrl) async {
    final uri = Uri.tryParse(callbackUrl);
    final code = uri?.queryParameters['code'];
    if (code == null || code.isEmpty) return false;

    final prefs = await SharedPreferences.getInstance();
    final clientId = prefs.getString(_prefClientId) ?? '';
    final verifier = prefs.getString(_prefVerifier) ?? '';
    if (clientId.isEmpty || verifier.isEmpty) return false;

    final res = await _client.post(
      Uri.parse('https://accounts.spotify.com/api/token'),
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: {
        'client_id': clientId,
        'grant_type': 'authorization_code',
        'code': code,
        'redirect_uri': redirectUri,
        'code_verifier': verifier,
      },
    );

    if (res.statusCode != 200) return false;
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    final accessToken = json['access_token']?.toString() ?? '';
    final refreshToken = json['refresh_token']?.toString() ?? '';
    final expiresIn = (json['expires_in'] as num?)?.toInt() ?? 3600;

    if (accessToken.isEmpty) return false;
    await prefs.setString(_prefAccessToken, accessToken);
    if (refreshToken.isNotEmpty) {
      await prefs.setString(_prefRefreshToken, refreshToken);
    }
    await prefs.setInt(
      _prefExpiresAt,
      DateTime.now().millisecondsSinceEpoch + (expiresIn - 60) * 1000,
    );
    return true;
  }

  Future<String?> _getValidAccessToken() async {
    final prefs = await SharedPreferences.getInstance();
    var token = prefs.getString(_prefAccessToken) ?? '';
    if (token.isEmpty) return null;

    final expiresAt = prefs.getInt(_prefExpiresAt) ?? 0;
    if (DateTime.now().millisecondsSinceEpoch < expiresAt) {
      return token;
    }

    final refreshToken = prefs.getString(_prefRefreshToken) ?? '';
    final clientId = prefs.getString(_prefClientId) ?? '';
    if (refreshToken.isEmpty || clientId.isEmpty) return token;

    final res = await _client.post(
      Uri.parse('https://accounts.spotify.com/api/token'),
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: {
        'client_id': clientId,
        'grant_type': 'refresh_token',
        'refresh_token': refreshToken,
      },
    );
    if (res.statusCode == 200) {
      final json = jsonDecode(res.body) as Map<String, dynamic>;
      token = json['access_token']?.toString() ?? token;
      final expiresIn = (json['expires_in'] as num?)?.toInt() ?? 3600;
      await prefs.setString(_prefAccessToken, token);
      await prefs.setInt(
        _prefExpiresAt,
        DateTime.now().millisecondsSinceEpoch + (expiresIn - 60) * 1000,
      );
    }
    return token;
  }

  Future<({String displayName, List<SpotifyTrackStat> leaderboard})?> fetchWebApiLeaderboard() async {
    final token = await _getValidAccessToken();
    if (token == null) return null;

    final headers = {'Authorization': 'Bearer $token'};
    final meRes = await _client.get(Uri.parse('https://api.spotify.com/v1/me'), headers: headers);
    if (meRes.statusCode != 200) return null;
    final meJson = jsonDecode(meRes.body) as Map<String, dynamic>;
    final displayName = meJson['display_name']?.toString() ?? 'Spotify User';

    final recentRes = await _client.get(
      Uri.parse('https://api.spotify.com/v1/me/player/recently-played?limit=50'),
      headers: headers,
    );

    final agg = <String, SpotifyTrackStat>{};
    if (recentRes.statusCode == 200) {
      final recJson = jsonDecode(recentRes.body) as Map<String, dynamic>;
      final items = recJson['items'] as List<dynamic>? ?? const [];
      for (final raw in items) {
        if (raw is! Map<String, dynamic>) continue;
        final track = raw['track'] as Map<String, dynamic>?;
        if (track == null) continue;
        final title = track['name']?.toString() ?? 'Unknown';
        final artists = (track['artists'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map((a) => a['name']?.toString() ?? '')
            .where((n) => n.isNotEmpty)
            .join(', ');
        final durationSec = ((track['duration_ms'] as num?)?.toInt() ?? 180000) ~/ 1000;
        final key = '$artists - $title';
        final prev = agg[key];
        if (prev == null) {
          agg[key] = SpotifyTrackStat(
            key: key,
            title: title,
            artist: artists.isEmpty ? 'Spotify' : artists,
            seconds: durationSec,
            plays: 1,
          );
        } else {
          agg[key] = SpotifyTrackStat(
            key: key,
            title: title,
            artist: prev.artist,
            seconds: prev.seconds + durationSec,
            plays: prev.plays + 1,
          );
        }
      }
    }

    final list = agg.values.toList()..sort((a, b) => b.seconds.compareTo(a.seconds));
    return (displayName: displayName, leaderboard: list.take(15).toList());
  }

  String _randomVerifier(int length) {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~';
    final rnd = Random.secure();
    return List.generate(length, (_) => chars[rnd.nextInt(chars.length)]).join();
  }
}
