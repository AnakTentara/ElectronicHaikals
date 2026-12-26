import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:e_haikals/data/models/remote_config_model.dart';
import 'package:e_haikals/data/services/android_device_service.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

enum UpdateStatus {
  idle,
  checking,
  downloading,
  paused,
  readyToInstall,
  installing,
  error,
}

enum ManualUpdateCheckResult {
  upToDate,
  updateFound,
  error,
}

class AppUpdateService extends ChangeNotifier {
  AppUpdateService({
    required AndroidDeviceService deviceService,
    this.baseUrl = 'https://be.haikaldev.my.id',
    Future<RemoteAppConfig> Function()? configFetcher,
  })  : _deviceService = deviceService,
        _configFetcher = configFetcher;

  final AndroidDeviceService _deviceService;
  final String baseUrl;
  final Future<RemoteAppConfig> Function()? _configFetcher;

  UpdateStatus _status = UpdateStatus.idle;
  double _progress = 0.0;
  int _receivedBytes = 0;
  int _totalBytes = 0;
  int _currentVersionCode = 0;
  String _latestVersionName = '';
  int _latestVersionCode = 0;
  String _releaseNotes = '';
  String? _downloadedApkPath;
  bool _needsInstallPermission = false;
  bool _dismissed = false;
  bool _minimized = false;
  String? _errorMessage;
  bool _isRunning = false;
  bool _pauseRequested = false;
  http.Client? _activeClient;
  RemoteAppConfig? _lastConfig;

  UpdateStatus get status => _status;
  double get progress => _progress;
  int get receivedBytes => _receivedBytes;
  int get totalBytes => _totalBytes;
  int get currentVersionCode => _currentVersionCode;
  String get latestVersionName => _latestVersionName;
  int get latestVersionCode => _latestVersionCode;
  String get releaseNotes => _releaseNotes;
  String? get downloadedApkPath => _downloadedApkPath;
  bool get needsInstallPermission => _needsInstallPermission;
  bool get dismissed => _dismissed;
  bool get minimized => _minimized;
  String? get errorMessage => _errorMessage;

  bool get shouldShowPrompt =>
      !_dismissed &&
      (_status == UpdateStatus.downloading ||
          _status == UpdateStatus.paused ||
          _status == UpdateStatus.readyToInstall ||
          _status == UpdateStatus.installing ||
          _status == UpdateStatus.error);

  /// Tetap pertahankan getter lama untuk kompatibilitas.
  bool get shouldShowBanner => shouldShowPrompt;

  Future<void> checkAndDownloadIfNeeded(
    RemoteAppConfig config, {
    bool openExpanded = false,
  }) async {
    _lastConfig = config;
    if (_isRunning) return;
    if (!config.apkAvailable ||
        config.apkVersionCode <= 0 ||
        config.apkDownloadUrl.isEmpty) {
      return;
    }

    _isRunning = true;
    _pauseRequested = false;
    try {
      _status = UpdateStatus.checking;
      _errorMessage = null;
      notifyListeners();

      final currentVersionCode = await _deviceService.getAppVersionCode();
      _currentVersionCode = currentVersionCode;
      if (currentVersionCode <= 0 || config.apkVersionCode <= currentVersionCode) {
        _status = UpdateStatus.idle;
        notifyListeners();
        return;
      }

      _latestVersionCode = config.apkVersionCode;
      _latestVersionName = config.apkVersionName;
      _totalBytes = config.apkSizeBytes;
      _releaseNotes = config.apkReleaseNotes.trim().isNotEmpty
          ? config.apkReleaseNotes.trim()
          : 'Pembaruan E-Haikal\'s! v${config.apkVersionName} (Build ${config.apkVersionCode}) siap diunduh dan dipasang otomatis.';
      _dismissed = false;
      if (openExpanded) _minimized = false;

      final tempDir = await getTemporaryDirectory();
      final apkFile = File('${tempDir.path}/E-Haikals-v${config.apkVersionCode}.apk');
      if (await apkFile.exists() &&
          await _verifySha256(apkFile, config.apkSha256)) {
        final len = await apkFile.length();
        _downloadedApkPath = apkFile.path;
        _receivedBytes = len;
        _totalBytes = len > 0 ? len : _totalBytes;
        _progress = 1.0;
        _status = UpdateStatus.readyToInstall;
        notifyListeners();
        return;
      }

      final downloadUrl = config.apkDownloadUrl.startsWith('http')
          ? config.apkDownloadUrl
          : '$baseUrl${config.apkDownloadUrl}';

      final partFile = File('${apkFile.path}.part');
      final existingBytes = await partFile.exists() ? await partFile.length() : 0;
      _receivedBytes = existingBytes;
      if (_totalBytes > 0 && existingBytes > 0) {
        _progress = (existingBytes / _totalBytes).clamp(0.0, 1.0);
      } else {
        _progress = 0.0;
      }

      _status = UpdateStatus.downloading;
      notifyListeners();

      final client = http.Client();
      _activeClient = client;
      IOSink? sink;

      try {
        final request = http.Request('GET', Uri.parse(downloadUrl));
        if (existingBytes > 0) {
          request.headers['Range'] = 'bytes=$existingBytes-';
        }
        final response = await client.send(request);

        if (response.statusCode == 416 && existingBytes > 0) {
          if (await partFile.exists()) await partFile.delete();
          _receivedBytes = 0;
          _progress = 0.0;
          throw const HttpException('Offset unduhan kadaluarsa, mencoba ulang...');
        }

        if (response.statusCode < 200 || response.statusCode >= 300) {
          throw HttpException('Download gagal (HTTP ${response.statusCode})');
        }

        final isPartial = response.statusCode == 206 && existingBytes > 0;
        var baseOffset = isPartial ? existingBytes : 0;

        if (!isPartial && await partFile.exists()) {
          await partFile.delete();
        }

        var expectedTotal = config.apkSizeBytes;
        if (isPartial) {
          final cr = response.headers['content-range'] ?? '';
          final slash = cr.lastIndexOf('/');
          if (slash >= 0) {
            final parsed = int.tryParse(cr.substring(slash + 1).trim()) ?? 0;
            if (parsed > 0) expectedTotal = parsed;
          } else if (response.contentLength != null) {
            expectedTotal = baseOffset + response.contentLength!;
          }
        } else if ((response.contentLength ?? 0) > 0) {
          expectedTotal = response.contentLength!;
        }
        _totalBytes = expectedTotal;

        var received = baseOffset;
        _receivedBytes = received;
        sink = partFile.openWrite(mode: isPartial ? FileMode.append : FileMode.write);
        var lastEmitMs = 0;

        await for (final chunk in response.stream) {
          if (_pauseRequested) break;
          sink.add(chunk);
          received += chunk.length;
          _receivedBytes = received;
          if (_totalBytes > 0) {
            _progress = (received / _totalBytes).clamp(0.0, 1.0);
          }
          final nowMs = DateTime.now().millisecondsSinceEpoch;
          if (nowMs - lastEmitMs >= 90 || (_totalBytes > 0 && received >= _totalBytes)) {
            lastEmitMs = nowMs;
            notifyListeners();
          }
        }
        await sink.flush();
        await sink.close();
        sink = null;
      } finally {
        try {
          await sink?.close();
        } catch (_) {}
        client.close();
        if (identical(_activeClient, client)) {
          _activeClient = null;
        }
      }

      if (_pauseRequested) {
        _status = UpdateStatus.paused;
        notifyListeners();
        return;
      }

      if (!await _verifySha256(partFile, config.apkSha256)) {
        if (await partFile.exists()) await partFile.delete();
        _receivedBytes = 0;
        _progress = 0.0;
        throw const FormatException('Checksum APK tidak cocok');
      }

      if (await apkFile.exists()) {
        await apkFile.delete();
      }
      await partFile.rename(apkFile.path);

      _downloadedApkPath = apkFile.path;
      _progress = 1.0;
      _status = UpdateStatus.readyToInstall;
      notifyListeners();
    } catch (e) {
      if (_pauseRequested) {
        _status = UpdateStatus.paused;
        _errorMessage = null;
      } else {
        _status = UpdateStatus.error;
        _errorMessage = e.toString();
      }
      notifyListeners();
    } finally {
      _isRunning = false;
    }
  }

  void pauseDownload() {
    if (_status != UpdateStatus.downloading) return;
    _pauseRequested = true;
    _status = UpdateStatus.paused;
    notifyListeners();
    try {
      _activeClient?.close();
    } catch (_) {}
  }

  Future<void> resumeDownload() async {
    final cfg = _lastConfig;
    if (cfg == null) return;
    _pauseRequested = false;
    _dismissed = false;
    await checkAndDownloadIfNeeded(cfg);
  }

  Future<ManualUpdateCheckResult> checkManually() async {
    if (_status == UpdateStatus.downloading ||
        _status == UpdateStatus.paused ||
        _status == UpdateStatus.readyToInstall) {
      _dismissed = false;
      _minimized = false;
      notifyListeners();
      return ManualUpdateCheckResult.updateFound;
    }
    final fetcher = _configFetcher;
    if (fetcher == null) {
      if (_lastConfig != null) {
        await checkAndDownloadIfNeeded(_lastConfig!, openExpanded: true);
        return _status == UpdateStatus.idle
            ? ManualUpdateCheckResult.upToDate
            : ManualUpdateCheckResult.updateFound;
      }
      return ManualUpdateCheckResult.upToDate;
    }
    try {
      _status = UpdateStatus.checking;
      notifyListeners();
      final cfg = await fetcher();
      await checkAndDownloadIfNeeded(cfg, openExpanded: true);
      if (_status == UpdateStatus.error) return ManualUpdateCheckResult.error;
      return _status == UpdateStatus.idle
          ? ManualUpdateCheckResult.upToDate
          : ManualUpdateCheckResult.updateFound;
    } catch (e) {
      _status = UpdateStatus.error;
      _errorMessage = e.toString();
      notifyListeners();
      return ManualUpdateCheckResult.error;
    }
  }

  void setMinimized(bool value) {
    if (_minimized == value) return;
    _minimized = value;
    notifyListeners();
  }

  void reopenPrompt() {
    _dismissed = false;
    _minimized = false;
    notifyListeners();
  }

  Future<bool> _verifySha256(File file, String expectedSha256) async {
    if (expectedSha256.trim().isEmpty) return true;
    final bytes = await file.readAsBytes();
    final actual = sha256.convert(bytes).toString().toLowerCase();
    return actual == expectedSha256.trim().toLowerCase();
  }

  Future<bool> installDownloadedUpdate() async {
    final path = _downloadedApkPath;
    if (path == null || path.isEmpty) return false;

    final canInstall = await _deviceService.canRequestPackageInstalls();
    if (!canInstall) {
      _needsInstallPermission = true;
      notifyListeners();
      await _deviceService.openInstallUnknownAppsSettings();
      return false;
    }

    _needsInstallPermission = false;
    _status = UpdateStatus.installing;
    notifyListeners();

    final launched = await _deviceService.installApk(path);
    if (!launched) {
      _status = UpdateStatus.readyToInstall;
      notifyListeners();
    }
    return launched;
  }

  void dismissBanner() {
    _dismissed = true;
    notifyListeners();
  }

  @override
  void dispose() {
    _pauseRequested = true;
    try {
      _activeClient?.close();
    } catch (_) {}
    super.dispose();
  }
}
