import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:e_haikals/data/models/device_stats_models.dart';
import 'package:e_haikals/data/models/web_monitor_models.dart';
import 'package:e_haikals/data/repositories/dashboard_repository.dart';
import 'package:e_haikals/data/repositories/device_repository.dart';

class StatsViewModel extends ChangeNotifier {
  StatsViewModel({
    required DeviceRepository deviceRepo,
    required DashboardRepository dashboardRepo,
  })  : _deviceRepo = deviceRepo,
        _dashboardRepo = dashboardRepo;

  final DeviceRepository _deviceRepo;
  final DashboardRepository _dashboardRepo;

  StreamSubscription<String>? _authSub;

  BatteryTelemetry _battery = const BatteryTelemetry(
    level: 0,
    isCharging: false,
    statusLabel: 'Memuat...',
    pluggedLabel: 'Baterai',
    healthLabel: 'Normal',
    temperatureC: 0,
    voltageMv: 0,
    currentMa: 0,
    technology: 'Li-ion',
  );
  BatteryTelemetry get battery => _battery;

  int _usageDays = 1;
  int get usageDays => _usageDays;

  DeviceUsageSnapshot _appUsage = const DeviceUsageSnapshot(
    granted: false,
    totalScreenTimeMs: 0,
    apps: [],
  );
  DeviceUsageSnapshot get appUsage => _appUsage;

  SpotifyStatsSnapshot _spotify = const SpotifyStatsSnapshot(
    listenerGranted: false,
    todaySeconds: 0,
    totalSeconds: 0,
    spotifyAppMsToday: 0,
    currentTrack: '',
    currentArtist: '',
    isPlaying: false,
    leaderboard: [],
  );
  SpotifyStatsSnapshot get spotify => _spotify;

  String _spotifyClientId = '';
  String get spotifyClientId => _spotifyClientId;

  WebsiteMonitorData? _webMonitor;
  WebsiteMonitorData? get webMonitor => _webMonitor;
  String? _webError;
  String? get webError => _webError;

  bool _loading = false;
  bool get loading => _loading;

  Future<void> init() async {
    _authSub?.cancel();
    _authSub = _deviceRepo.authCallbacks.listen((uri) async {
      final ok = await _deviceRepo.processSpotifyCallback(uri);
      if (ok) await refreshDeviceStats();
    });
    await _deviceRepo.checkPendingAuthCallback();
    final cfg = await _dashboardRepo.getCachedRemoteConfig();
    _spotifyClientId = cfg.spotifyClientId;
    await refreshAll();
  }

  Future<void> refreshAll() async {
    _loading = true;
    notifyListeners();
    final cfg = await _dashboardRepo.syncRemoteConfig();
    _spotifyClientId = cfg.spotifyClientId;
    await Future.wait([
      refreshDeviceStats(),
      refreshWebMonitor(),
    ]);
    _loading = false;
    notifyListeners();
  }

  Future<void> refreshBatteryOnly() async {
    _battery = await _deviceRepo.getBatteryTelemetry();
    notifyListeners();
  }

  Future<void> refreshDeviceStats() async {
    _battery = await _deviceRepo.getBatteryTelemetry();
    _appUsage = await _deviceRepo.getAppUsage(days: _usageDays);
    _spotify = await _deviceRepo.getSpotifyStats();
    notifyListeners();
  }

  Future<void> setUsageDays(int days) async {
    _usageDays = days;
    _appUsage = await _deviceRepo.getAppUsage(days: days);
    notifyListeners();
  }

  Future<void> openUsagePermission() => _deviceRepo.openUsageSettings();
  Future<void> openNotificationPermission() => _deviceRepo.openNotificationSettings();

  Future<bool> connectSpotifyFromRemoteConfig() async {
    final cfg = await _dashboardRepo.syncRemoteConfig();
    _spotifyClientId = cfg.spotifyClientId.trim();
    notifyListeners();
    if (_spotifyClientId.isEmpty) return false;
    await _deviceRepo.startSpotifyConnect(_spotifyClientId);
    return true;
  }

  Future<void> disconnectSpotify() async {
    await _deviceRepo.disconnectSpotify();
    await refreshDeviceStats();
  }

  Future<void> refreshWebMonitor() async {
    _webError = null;
    try {
      _webMonitor = await _dashboardRepo.getWebsiteMonitor();
    } catch (_) {
      _webError = 'Tidak dapat terhubung ke be.haikaldev.my.id';
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
