import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:e_haikals/data/repositories/dashboard_repository.dart';
import 'package:e_haikals/data/repositories/device_repository.dart';
import 'package:e_haikals/data/repositories/essentials_repository.dart';
import 'package:e_haikals/data/repositories/finance_repository.dart';
import 'package:e_haikals/data/repositories/notes_repository.dart';
import 'package:e_haikals/data/services/android_device_service.dart';
import 'package:e_haikals/data/services/app_update_service.dart';
import 'package:e_haikals/data/services/backend_api_service.dart';
import 'package:e_haikals/data/services/local_db_service.dart';
import 'package:e_haikals/data/services/spotify_api_service.dart';
import 'package:e_haikals/data/services/weather_service.dart';
import 'package:e_haikals/ui/core/tokens.dart';
import 'package:e_haikals/ui/features/essentials/essentials_view_model.dart';
import 'package:e_haikals/ui/features/finance/finance_view_model.dart';
import 'package:e_haikals/ui/features/home/home_view_model.dart';
import 'package:e_haikals/ui/features/relation/relation_view_model.dart';
import 'package:e_haikals/ui/features/haikaru/haikaru_view_model.dart';
import 'package:e_haikals/ui/features/shell/main_shell.dart';
import 'package:e_haikals/ui/features/splash/splash_view.dart';
import 'package:e_haikals/ui/features/stats/stats_view_model.dart';
import 'package:e_haikals/ui/features/tools/tools_view_model.dart';
import 'package:e_haikals/ui/features/whiteboard/whiteboard_view_model.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
    ),
  );
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  runApp(const EHaikalsApp());
}

class EHaikalsApp extends StatefulWidget {
  const EHaikalsApp({super.key});

  @override
  State<EHaikalsApp> createState() => _EHaikalsAppState();
}

class _EHaikalsAppState extends State<EHaikalsApp> {
  final AppThemeController _themeController = AppThemeController();

  late final LocalDbService _localDb = LocalDbService();
  late final AndroidDeviceService _androidDevice = AndroidDeviceService();
  late final BackendApiService _backendApi = BackendApiService();
  late final WeatherService _weatherService = WeatherService();
  late final SpotifyApiService _spotifyApi = SpotifyApiService();

  late final FinanceRepository _financeRepo =
      FinanceRepository(localDb: _localDb, api: _backendApi);
  late final NotesRepository _notesRepo =
      NotesRepository(localDb: _localDb, api: _backendApi);
  late final EssentialsRepository _essentialsRepo = EssentialsRepository(
    localDb: _localDb,
    api: _backendApi,
    deviceService: _androidDevice,
  );
  late final DashboardRepository _dashboardRepo =
      DashboardRepository(api: _backendApi, weatherService: _weatherService);
  late final DeviceRepository _deviceRepo = DeviceRepository(
      deviceService: _androidDevice, spotifyService: _spotifyApi);

  late final HomeViewModel _homeVm = HomeViewModel(repository: _dashboardRepo);
  late final FinanceViewModel _financeVm =
      FinanceViewModel(repository: _financeRepo);
  late final WhiteboardViewModel _whiteboardVm =
      WhiteboardViewModel(repository: _notesRepo);
  late final EssentialsViewModel _essentialsVm = EssentialsViewModel(
    repository: _essentialsRepo,
    deviceService: _androidDevice,
  );
  late final StatsViewModel _statsVm =
      StatsViewModel(deviceRepo: _deviceRepo, dashboardRepo: _dashboardRepo);
  late final ToolsViewModel _toolsVm = ToolsViewModel(
    deviceRepo: _deviceRepo,
    dashboardRepo: _dashboardRepo,
  );
  late final RelationViewModel _relationVm = RelationViewModel();
  late final HaikaruViewModel _haikaruVm = HaikaruViewModel();
  late final AppUpdateService _updateService = AppUpdateService(
    deviceService: _androidDevice,
    configFetcher: _dashboardRepo.syncRemoteConfig,
  );

  bool _isBooting = true;
  double _bootProgress = 0.12;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await _themeController.loadSavedPreference();
    final remoteCfg = await _dashboardRepo.syncRemoteConfig();
    _themeController.setDark(remoteCfg.appThemeDark);
    if (mounted) setState(() => _bootProgress = 0.35);

    _homeVm.start();
    await Future.wait([
      _financeVm.loadLocal(),
      _whiteboardVm.load(),
      _essentialsVm.init(),
    ]);
    if (mounted) setState(() => _bootProgress = 0.72);

    await Future.wait([
      _statsVm.init(),
      _toolsVm.init(),
    ]);
    if (mounted) setState(() => _bootProgress = 1.0);

    // Let the progress ring smoothly complete to 100% before fading into Home
    await Future<void>.delayed(const Duration(milliseconds: 420));
    if (mounted) {
      setState(() => _isBooting = false);
    }

    // Background sync quietly after UI is visible
    _financeVm.syncNow();
    _essentialsVm.syncNow();
    _updateService.checkAndDownloadIfNeeded(remoteCfg);
  }

  @override
  void dispose() {
    _homeVm.dispose();
    _financeVm.dispose();
    _whiteboardVm.dispose();
    _essentialsVm.dispose();
    _statsVm.dispose();
    _toolsVm.dispose();
    _relationVm.dispose();
    _haikaruVm.dispose();
    _updateService.dispose();
    _androidDevice.dispose();
    _themeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppThemeScope(
      controller: _themeController,
      child: ListenableBuilder(
        listenable: _themeController,
        builder: (context, _) {
          return MaterialApp(
            title: "E-Haikal's!",
            debugShowCheckedModeBanner: false,
            theme: AppTypography.buildTheme(Brightness.light),
            darkTheme: AppTypography.buildTheme(Brightness.dark),
            themeMode:
                _themeController.isDark ? ThemeMode.dark : ThemeMode.light,
            home: AnimatedSwitcher(
              duration: const Duration(milliseconds: 420),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: _isBooting
                  ? SplashLoadingView(
                      key: const ValueKey('splash'),
                      progress: _bootProgress,
                    )
                  : MainShell(
                      key: const ValueKey('main'),
                      homeVm: _homeVm,
                      financeVm: _financeVm,
                      whiteboardVm: _whiteboardVm,
                      essentialsVm: _essentialsVm,
                      statsVm: _statsVm,
                      toolsVm: _toolsVm,
                      relationVm: _relationVm,
                      haikaruVm: _haikaruVm,
                      deviceService: _androidDevice,
                      updateService: _updateService,
                    ),
            ),
          );
        },
      ),
    );
  }
}
