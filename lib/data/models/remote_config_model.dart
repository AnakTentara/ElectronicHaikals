class RemoteAppConfig {
  const RemoteAppConfig({
    this.weatherCity = 'Muara Enim',
    this.weatherLat = -3.6667,
    this.weatherLon = 103.7500,
    this.socialTiktok = '@shakaru25',
    this.socialInstagram = '@haikal_mabrur',
    this.socialYoutube = '@AnakTentaraIDN',
    this.spotifyClientId = '',
    this.favoriteApps = const [
      'com.spotify.music',
      'com.whatsapp',
      'com.instagram.android',
      'com.google.android.youtube',
      'com.zhiliaoapp.musically',
    ],
    this.appThemeDark = false,
    this.apkAvailable = false,
    this.apkVersionCode = 2,
    this.apkVersionName = '1.0.0',
    this.apkSizeBytes = 0,
    this.apkSha256 = '',
    this.apkDownloadUrl = '',
    this.apkReleaseNotes = '',
  });

  final String weatherCity;
  final double weatherLat;
  final double weatherLon;
  final String socialTiktok;
  final String socialInstagram;
  final String socialYoutube;
  final String spotifyClientId;
  final List<String> favoriteApps;
  final bool appThemeDark;
  final bool apkAvailable;
  final int apkVersionCode;
  final String apkVersionName;
  final int apkSizeBytes;
  final String apkSha256;
  final String apkDownloadUrl;
  final String apkReleaseNotes;

  factory RemoteAppConfig.fromJson(Map<String, dynamic> json) {
    final apk = json['apkLatest'] as Map<String, dynamic>? ?? const {};
    return RemoteAppConfig(
      weatherCity: json['weatherCity']?.toString() ?? 'Muara Enim',
      weatherLat: (json['weatherLat'] as num?)?.toDouble() ?? -3.6667,
      weatherLon: (json['weatherLon'] as num?)?.toDouble() ?? 103.7500,
      socialTiktok: json['socialTiktok']?.toString() ?? '@shakaru25',
      socialInstagram: json['socialInstagram']?.toString() ?? '@haikal_mabrur',
      socialYoutube: json['socialYoutube']?.toString() ?? '@AnakTentaraIDN',
      spotifyClientId: json['spotifyClientId']?.toString() ?? '',
      favoriteApps: (json['favoriteApps'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .where((e) => e.isNotEmpty)
          .toList(),
      appThemeDark: json['appThemeDark'] == true,
      apkAvailable: apk['available'] == true,
      apkVersionCode: (apk['versionCode'] as num?)?.toInt() ?? 2,
      apkVersionName: apk['versionName']?.toString() ?? '1.0.0',
      apkSizeBytes: (apk['sizeBytes'] as num?)?.toInt() ?? 0,
      apkSha256: apk['sha256']?.toString() ?? '',
      apkDownloadUrl: apk['downloadUrl']?.toString() ?? '',
      apkReleaseNotes: apk['releaseNotes']?.toString() ?? '',
    );
  }
}
