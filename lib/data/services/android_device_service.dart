import 'dart:async';

import 'package:flutter/services.dart';
import 'package:e_haikals/data/models/device_stats_models.dart';

class AndroidDeviceService {
  AndroidDeviceService() {
    _channel.setMethodCallHandler(_handleIncomingCall);
  }

  static const MethodChannel _channel =
      MethodChannel('id.haikaldev.electronichaikal/device');
  final StreamController<String> _authCallbackController =
      StreamController<String>.broadcast();
  final StreamController<void> _haikaruTriggerController =
      StreamController<void>.broadcast();
  bool _pendingHaikaruTrigger = false;

  Stream<String> get onAuthCallback => _authCallbackController.stream;
  Stream<void> get onHaikaruTrigger => _haikaruTriggerController.stream;

  bool consumePendingHaikaruTrigger() {
    final pending = _pendingHaikaruTrigger;
    _pendingHaikaruTrigger = false;
    return pending;
  }

  Future<dynamic> _handleIncomingCall(MethodCall call) async {
    if (call.method == 'onAuthCallback' && call.arguments is String) {
      _authCallbackController.add(call.arguments as String);
    } else if (call.method == 'onHaikaruTrigger') {
      _pendingHaikaruTrigger = true;
      _haikaruTriggerController.add(null);
    }
  }

  Future<BatteryTelemetry> getBatteryStats() async {
    try {
      final raw =
          await _channel.invokeMapMethod<Object?, Object?>('getBatteryStats');
      if (raw != null) return BatteryTelemetry.fromMap(raw);
    } catch (_) {}
    return const BatteryTelemetry(
      level: 85,
      isCharging: false,
      statusLabel: 'Simulasi',
      pluggedLabel: 'Baterai',
      healthLabel: 'Prima',
      temperatureC: 32.0,
      voltageMv: 4120,
      currentMa: -320,
      technology: 'Li-ion',
    );
  }

  Future<bool> hasUsagePermission() async {
    try {
      return (await _channel.invokeMethod<bool>('hasUsagePermission')) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> openUsageSettings() async {
    try {
      await _channel.invokeMethod('openUsageSettings');
    } catch (_) {}
  }

  Future<DeviceUsageSnapshot> getAppUsageStats({int days = 1}) async {
    try {
      final raw = await _channel.invokeMapMethod<Object?, Object?>(
        'getAppUsageStats',
        {'days': days},
      );
      if (raw != null) {
        final granted = raw['granted'] == true;
        final totalMs = (raw['totalScreenTimeMs'] as num?)?.toInt() ?? 0;
        final rawApps = raw['apps'] as List<dynamic>? ?? const [];
        final apps = rawApps
            .whereType<Map<Object?, Object?>>()
            .map(AppUsageItem.fromMap)
            .toList();
        return DeviceUsageSnapshot(
          granted: granted,
          totalScreenTimeMs: totalMs,
          apps: apps,
        );
      }
    } catch (_) {}
    return const DeviceUsageSnapshot(
        granted: false, totalScreenTimeMs: 0, apps: []);
  }

  Future<List<InstalledAppInfo>> getInstalledApps() async {
    try {
      final list = await _channel.invokeListMethod<dynamic>('getInstalledApps');
      if (list != null) {
        return list
            .whereType<Map<Object?, Object?>>()
            .map(InstalledAppInfo.fromMap)
            .toList();
      }
    } catch (_) {}
    return const [];
  }

  Future<bool> launchApp(String packageName) async {
    try {
      return (await _channel
              .invokeMethod<bool>('launchApp', {'packageName': packageName})) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> hasNotificationListenerPermission() async {
    try {
      return (await _channel
              .invokeMethod<bool>('hasNotificationListenerPermission')) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<void> openNotificationListenerSettings() async {
    try {
      await _channel.invokeMethod('openNotificationListenerSettings');
    } catch (_) {}
  }

  Future<SpotifyStatsSnapshot> getSpotifyLocalStats() async {
    try {
      final raw = await _channel
          .invokeMapMethod<Object?, Object?>('getSpotifyLocalStats');
      if (raw != null) {
        final rawLb = raw['leaderboard'] as List<dynamic>? ?? const [];
        return SpotifyStatsSnapshot(
          listenerGranted: raw['listenerGranted'] == true,
          todaySeconds: (raw['todaySeconds'] as num?)?.toInt() ?? 0,
          totalSeconds: (raw['totalSeconds'] as num?)?.toInt() ?? 0,
          spotifyAppMsToday: (raw['spotifyAppMsToday'] as num?)?.toInt() ?? 0,
          currentTrack: raw['currentTrack']?.toString() ?? '',
          currentArtist: raw['currentArtist']?.toString() ?? '',
          isPlaying: raw['isPlaying'] == true,
          leaderboard: rawLb
              .whereType<Map<Object?, Object?>>()
              .map(SpotifyTrackStat.fromMap)
              .toList(),
        );
      }
    } catch (_) {}
    return const SpotifyStatsSnapshot(
      listenerGranted: false,
      todaySeconds: 0,
      totalSeconds: 0,
      spotifyAppMsToday: 0,
      currentTrack: '',
      currentArtist: '',
      isPlaying: false,
      leaderboard: [],
    );
  }

  Future<String?> startVoiceRecognition() async {
    try {
      final raw = await _channel.invokeMapMethod<Object?, Object?>(
        'startVoiceRecognition',
      );
      final mapped = raw?.map((key, value) => MapEntry(key.toString(), value));
      if (mapped?['ok'] == true) return mapped?['text']?.toString();
    } catch (_) {}
    return null;
  }

  Future<String?> consumePendingAuthCallback() async {
    try {
      final uri = await _channel.invokeMethod<String>('getPendingAuthCallback');
      if (uri != null && uri.isNotEmpty) {
        await _channel.invokeMethod('clearPendingAuthCallback');
      }
      return uri;
    } catch (_) {
      return null;
    }
  }

  Future<int> getAppVersionCode() async {
    try {
      return (await _channel.invokeMethod<int>('getAppVersionCode')) ?? 0;
    } catch (_) {
      return 0;
    }
  }

  Future<bool> canRequestPackageInstalls() async {
    try {
      return (await _channel.invokeMethod<bool>('canRequestPackageInstalls')) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<void> openInstallUnknownAppsSettings() async {
    try {
      await _channel.invokeMethod('openInstallUnknownAppsSettings');
    } catch (_) {}
  }

  Future<bool> installApk(String filePath) async {
    try {
      return (await _channel.invokeMethod<bool>(
            'installApk',
            {'filePath': filePath},
          )) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> hasNotificationPermission() async {
    try {
      return (await _channel.invokeMethod<bool>('hasNotificationPermission')) ??
          true;
    } catch (_) {
      return true;
    }
  }

  Future<bool> requestNotificationPermission() async {
    try {
      return (await _channel
              .invokeMethod<bool>('requestNotificationPermission')) ??
          true;
    } catch (_) {
      return true;
    }
  }

  Future<bool> canScheduleExactAlarms() async {
    try {
      return (await _channel.invokeMethod<bool>('canScheduleExactAlarms')) ??
          true;
    } catch (_) {
      return true;
    }
  }

  Future<void> openExactAlarmSettings() async {
    try {
      await _channel.invokeMethod('openExactAlarmSettings');
    } catch (_) {}
  }

  Future<bool> scheduleReminderAlarm({
    required String id,
    required String title,
    required String body,
    required int triggerAtMs,
    String repeatRule = 'none',
    bool isAlarm = false,
    bool soundEnabled = true,
  }) async {
    try {
      return (await _channel.invokeMethod<bool>('scheduleReminderAlarm', {
            'id': id,
            'title': title,
            'body': body,
            'triggerAtMs': triggerAtMs,
            'repeatRule': repeatRule,
            'isAlarm': isAlarm,
            'soundEnabled': soundEnabled,
          })) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<void> cancelReminderAlarm(String id) async {
    try {
      await _channel.invokeMethod('cancelReminderAlarm', {'id': id});
    } catch (_) {}
  }

  Future<bool> showInstantNotification({
    required String id,
    required String title,
    required String body,
    bool isAlarm = false,
  }) async {
    try {
      return (await _channel.invokeMethod<bool>('showInstantNotification', {
            'id': id,
            'title': title,
            'body': body,
            'isAlarm': isAlarm,
          })) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<void> stopActiveAlarm() async {
    try {
      await _channel.invokeMethod('stopActiveAlarm');
    } catch (_) {}
  }

  Future<bool> isScreenInteractive() async {
    try {
      return (await _channel.invokeMethod<bool>('isScreenInteractive')) ?? true;
    } catch (_) {
      return true;
    }
  }

  Future<List<Map<String, dynamic>>> pickImages({int maxCount = 8}) async {
    try {
      final list = await _channel.invokeListMethod<dynamic>(
        'pickImages',
        {'maxCount': maxCount},
      );
      if (list == null) return const [];
      return list
          .whereType<Map<Object?, Object?>>()
          .map((m) => m.map((k, v) => MapEntry(k.toString(), v)))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<Map<String, dynamic>?> pickBoardMedia(String kind) async {
    try {
      final raw = await _channel.invokeMapMethod<Object?, Object?>(
        'pickBoardMedia',
        {'kind': kind},
      );
      if (raw == null) return null;
      return raw.map((k, v) => MapEntry(k.toString(), v));
    } catch (_) {
      return null;
    }
  }

  Future<bool> hasAudioPermission() async {
    try {
      return (await _channel.invokeMethod<bool>('hasAudioPermission')) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> requestAudioPermission() async {
    try {
      return (await _channel.invokeMethod<bool>('requestAudioPermission')) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>> startAudioRecording() async {
    try {
      final raw = await _channel
          .invokeMapMethod<Object?, Object?>('startAudioRecording');
      if (raw != null) return raw.map((k, v) => MapEntry(k.toString(), v));
    } catch (_) {}
    return const {'ok': false, 'error': 'Gagal memulai rekaman'};
  }

  Future<Map<String, dynamic>?> stopAudioRecording() async {
    try {
      final raw = await _channel
          .invokeMapMethod<Object?, Object?>('stopAudioRecording');
      if (raw != null) return raw.map((k, v) => MapEntry(k.toString(), v));
    } catch (_) {}
    return null;
  }

  Future<void> cancelAudioRecording() async {
    try {
      await _channel.invokeMethod('cancelAudioRecording');
    } catch (_) {}
  }

  Future<bool> playAudioFile(String path) async {
    try {
      return (await _channel
              .invokeMethod<bool>('playAudioFile', {'path': path})) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<void> pauseAudio() async {
    try {
      await _channel.invokeMethod('pauseAudio');
    } catch (_) {}
  }

  Future<void> stopAudio() async {
    try {
      await _channel.invokeMethod('stopAudio');
    } catch (_) {}
  }

  Future<Map<String, dynamic>> getAudioStatus() async {
    try {
      final raw =
          await _channel.invokeMapMethod<Object?, Object?>('getAudioStatus');
      if (raw != null) return raw.map((k, v) => MapEntry(k.toString(), v));
    } catch (_) {}
    return const {
      'playing': false,
      'paused': false,
      'path': '',
      'positionMs': 0,
      'durationMs': 0
    };
  }

  Future<bool> seekAudio(int positionMs) async {
    try {
      return (await _channel
              .invokeMethod<bool>('seekAudio', {'positionMs': positionMs})) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>?> capturePhoto() async {
    try {
      final raw =
          await _channel.invokeMapMethod<Object?, Object?>('capturePhoto');
      if (raw == null) return null;
      return raw.map((k, v) => MapEntry(k.toString(), v));
    } catch (_) {
      return null;
    }
  }

  Future<bool> openVideoPlayer(String path) async {
    try {
      return (await _channel
              .invokeMethod<bool>('openVideoPlayer', {'path': path})) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>?> compressImageToBase64(
    String path, {
    int maxDim = 1440,
    int quality = 82,
  }) async {
    try {
      final raw = await _channel.invokeMapMethod<Object?, Object?>(
        'compressImageToBase64',
        {'path': path, 'maxDim': maxDim, 'quality': quality},
      );
      if (raw == null) return null;
      return raw.map((k, v) => MapEntry(k.toString(), v));
    } catch (_) {
      return null;
    }
  }

  Future<bool> openLocalFile(String path, {String mimeType = ''}) async {
    try {
      return (await _channel.invokeMethod<bool>(
            'openLocalFile',
            {'path': path, 'mimeType': mimeType},
          )) ??
          false;
    } catch (_) {
      return false;
    }
  }

  void dispose() {
    _authCallbackController.close();
    _haikaruTriggerController.close();
  }
}
