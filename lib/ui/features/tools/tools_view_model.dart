import 'package:flutter/foundation.dart';
import 'package:e_haikals/data/models/device_stats_models.dart';
import 'package:e_haikals/data/repositories/dashboard_repository.dart';
import 'package:e_haikals/data/repositories/device_repository.dart';

class ToolsViewModel extends ChangeNotifier {
  ToolsViewModel({
    required DeviceRepository deviceRepo,
    required DashboardRepository dashboardRepo,
  })  : _deviceRepo = deviceRepo,
        _dashboardRepo = dashboardRepo;

  final DeviceRepository _deviceRepo;
  final DashboardRepository _dashboardRepo;

  List<InstalledAppInfo> _installedApps = const [];
  List<InstalledAppInfo> get installedApps => _installedApps;

  List<String> _favoritePackages = const [];
  List<String> get favoritePackages => _favoritePackages;

  bool _loadingApps = false;
  bool get loadingApps => _loadingApps;

  List<InstalledAppInfo> get favoriteApps {
    final map = {for (final app in _installedApps) app.packageName: app};
    return _favoritePackages
        .map((pkg) => map[pkg] ?? InstalledAppInfo(packageName: pkg, appName: _shortLabel(pkg)))
        .toList();
  }

  Future<void> init() async {
    _loadingApps = true;
    notifyListeners();
    try {
      final cfg = await _dashboardRepo.syncRemoteConfig();
      _favoritePackages = cfg.favoriteApps;
      _installedApps = await _deviceRepo.getInstalledApps();
      _dashboardRepo.uploadDeviceAppsCatalog(_installedApps);
    } finally {
      _loadingApps = false;
      notifyListeners();
    }
  }

  Future<void> refreshFavorites() async {
    final cfg = await _dashboardRepo.syncRemoteConfig();
    _favoritePackages = cfg.favoriteApps;
    _installedApps = await _deviceRepo.getInstalledApps();
    _dashboardRepo.uploadDeviceAppsCatalog(_installedApps);
    notifyListeners();
  }

  Future<bool> launchApp(String packageName) => _deviceRepo.launchApp(packageName);

  String _shortLabel(String pkg) {
    final parts = pkg.split('.');
    return parts.isNotEmpty ? parts.last : pkg;
  }
}
