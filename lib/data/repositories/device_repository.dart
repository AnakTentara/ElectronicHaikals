import 'package:e_haikals/data/models/device_stats_models.dart';
import 'package:e_haikals/data/services/android_device_service.dart';
import 'package:e_haikals/data/services/spotify_api_service.dart';

class DeviceRepository {
  DeviceRepository({
    required AndroidDeviceService deviceService,
    required SpotifyApiService spotifyService,
  })  : _deviceService = deviceService,
        _spotifyService = spotifyService;

  final AndroidDeviceService _deviceService;
  final SpotifyApiService _spotifyService;

  Stream<String> get authCallbacks => _deviceService.onAuthCallback;

  Future<BatteryTelemetry> getBatteryTelemetry() => _deviceService.getBatteryStats();
  Future<bool> hasUsagePermission() => _deviceService.hasUsagePermission();
  Future<void> openUsageSettings() => _deviceService.openUsageSettings();
  Future<DeviceUsageSnapshot> getAppUsage({int days = 1}) =>
      _deviceService.getAppUsageStats(days: days);

  Future<bool> hasNotificationPermission() =>
      _deviceService.hasNotificationListenerPermission();
  Future<void> openNotificationSettings() =>
      _deviceService.openNotificationListenerSettings();

  Future<List<InstalledAppInfo>> getInstalledApps() => _deviceService.getInstalledApps();
  Future<bool> launchApp(String packageName) => _deviceService.launchApp(packageName);

  Future<String> getSpotifyClientId() => _spotifyService.getClientId();
  Future<void> startSpotifyConnect(String clientId) => _spotifyService.startOAuthPkce(clientId);
  Future<void> disconnectSpotify() => _spotifyService.disconnect();

  Future<bool> processSpotifyCallback(String uri) => _spotifyService.handleAuthCallback(uri);

  Future<void> checkPendingAuthCallback() async {
    final pending = await _deviceService.consumePendingAuthCallback();
    if (pending != null && pending.isNotEmpty) {
      await _spotifyService.handleAuthCallback(pending);
    }
  }

  Future<SpotifyStatsSnapshot> getSpotifyStats() async {
    final local = await _deviceService.getSpotifyLocalStats();
    final connected = await _spotifyService.isConnected();
    if (!connected) return local;

    try {
      final apiData = await _spotifyService.fetchWebApiLeaderboard();
      if (apiData != null) {
        return SpotifyStatsSnapshot(
          listenerGranted: local.listenerGranted,
          todaySeconds: local.todaySeconds,
          totalSeconds: local.totalSeconds,
          spotifyAppMsToday: local.spotifyAppMsToday,
          currentTrack: local.currentTrack,
          currentArtist: local.currentArtist,
          isPlaying: local.isPlaying,
          leaderboard: local.leaderboard,
          webApiConnected: true,
          webApiDisplayName: apiData.displayName,
          webApiTracks: apiData.leaderboard,
        );
      }
    } catch (_) {
      // Fallback gracefully to local tracking
    }
    return local;
  }
}
