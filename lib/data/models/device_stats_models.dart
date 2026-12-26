import 'dart:convert';
import 'dart:typed_data';

class BatteryTelemetry {
  const BatteryTelemetry({
    required this.level,
    required this.isCharging,
    required this.statusLabel,
    required this.pluggedLabel,
    required this.healthLabel,
    required this.temperatureC,
    required this.voltageMv,
    required this.currentMa,
    required this.technology,
  });

  final int level;
  final bool isCharging;
  final String statusLabel;
  final String pluggedLabel;
  final String healthLabel;
  final double temperatureC;
  final int voltageMv;
  final double currentMa;
  final String technology;

  factory BatteryTelemetry.fromMap(Map<Object?, Object?> map) {
    return BatteryTelemetry(
      level: (map['level'] as num?)?.toInt() ?? -1,
      isCharging: map['isCharging'] == true,
      statusLabel: map['statusLabel']?.toString() ?? 'Normal',
      pluggedLabel: map['pluggedLabel']?.toString() ?? 'Baterai',
      healthLabel: map['healthLabel']?.toString() ?? 'Prima',
      temperatureC: (map['temperatureC'] as num?)?.toDouble() ?? 0.0,
      voltageMv: (map['voltageMv'] as num?)?.toInt() ?? 0,
      currentMa: (map['currentMa'] as num?)?.toDouble() ?? 0.0,
      technology: map['technology']?.toString() ?? 'Li-ion',
    );
  }
}

class AppUsageItem {
  const AppUsageItem({
    required this.packageName,
    required this.appName,
    required this.totalMs,
    required this.lastUsedMs,
    this.iconBytes,
  });

  final String packageName;
  final String appName;
  final int totalMs;
  final int lastUsedMs;
  final Uint8List? iconBytes;

  factory AppUsageItem.fromMap(Map<Object?, Object?> map) {
    final b64 = map['iconBase64']?.toString();
    return AppUsageItem(
      packageName: map['packageName']?.toString() ?? '',
      appName: map['appName']?.toString() ?? '',
      totalMs: (map['totalMs'] as num?)?.toInt() ?? 0,
      lastUsedMs: (map['lastUsedMs'] as num?)?.toInt() ?? 0,
      iconBytes: (b64 != null && b64.isNotEmpty) ? base64Decode(b64) : null,
    );
  }
}

class DeviceUsageSnapshot {
  const DeviceUsageSnapshot({
    required this.granted,
    required this.totalScreenTimeMs,
    required this.apps,
  });

  final bool granted;
  final int totalScreenTimeMs;
  final List<AppUsageItem> apps;
}

class InstalledAppInfo {
  const InstalledAppInfo({
    required this.packageName,
    required this.appName,
    this.iconBytes,
  });

  final String packageName;
  final String appName;
  final Uint8List? iconBytes;

  factory InstalledAppInfo.fromMap(Map<Object?, Object?> map) {
    final b64 = map['iconBase64']?.toString();
    return InstalledAppInfo(
      packageName: map['packageName']?.toString() ?? '',
      appName: map['appName']?.toString() ?? '',
      iconBytes: (b64 != null && b64.isNotEmpty) ? base64Decode(b64) : null,
    );
  }
}

class SpotifyTrackStat {
  const SpotifyTrackStat({
    required this.key,
    required this.title,
    required this.artist,
    required this.seconds,
    required this.plays,
  });

  final String key;
  final String title;
  final String artist;
  final int seconds;
  final int plays;

  factory SpotifyTrackStat.fromMap(Map<Object?, Object?> map) {
    return SpotifyTrackStat(
      key: map['key']?.toString() ?? '',
      title: map['title']?.toString() ?? 'Unknown',
      artist: map['artist']?.toString() ?? 'Unknown Artist',
      seconds: (map['seconds'] as num?)?.toInt() ?? 0,
      plays: (map['plays'] as num?)?.toInt() ?? 1,
    );
  }
}

class SpotifyStatsSnapshot {
  const SpotifyStatsSnapshot({
    required this.listenerGranted,
    required this.todaySeconds,
    required this.totalSeconds,
    required this.spotifyAppMsToday,
    required this.currentTrack,
    required this.currentArtist,
    required this.isPlaying,
    required this.leaderboard,
    this.webApiConnected = false,
    this.webApiDisplayName = '',
    this.webApiTracks = const [],
  });

  final bool listenerGranted;
  final int todaySeconds;
  final int totalSeconds;
  final int spotifyAppMsToday;
  final String currentTrack;
  final String currentArtist;
  final bool isPlaying;
  final List<SpotifyTrackStat> leaderboard;
  final bool webApiConnected;
  final String webApiDisplayName;
  final List<SpotifyTrackStat> webApiTracks;
}
