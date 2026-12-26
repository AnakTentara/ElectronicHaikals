import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:e_haikals/data/models/weather_news_social_models.dart';
import 'package:e_haikals/data/repositories/dashboard_repository.dart';

class HomeViewModel extends ChangeNotifier {
  HomeViewModel({required DashboardRepository repository}) : _repo = repository;

  final DashboardRepository _repo;
  Timer? _clockTimer;
  Timer? _foregroundRefreshTimer;
  bool _isForeground = true;
  String? _lastNewsEditionDate;

  final ValueNotifier<DateTime> clockNotifier = ValueNotifier<DateTime>(DateTime.now());
  DateTime get now => clockNotifier.value;

  WeatherData? _weather;
  WeatherData? get weather => _weather;
  bool _weatherLoading = false;
  bool get weatherLoading => _weatherLoading;
  String? _weatherError;
  String? get weatherError => _weatherError;

  Map<String, SocialStat> _social = const {};
  Map<String, SocialStat> get social => _social;
  bool _socialLoading = false;
  bool get socialLoading => _socialLoading;
  bool _socialOffline = false;
  bool get socialOffline => _socialOffline;

  List<NewsArticle> _news = const [];
  List<NewsArticle> get news => _news;
  String _selectedCategory = 'Semua';
  String get selectedCategory => _selectedCategory;
  bool _newsLoading = false;
  bool get newsLoading => _newsLoading;
  String? _newsError;
  String? get newsError => _newsError;

  static const List<String> newsCategories = [
    'Semua',
    'Teknologi & AI',
    'Coding & Dev',
    'Finansial',
    'Berita Indonesia',
  ];

  static String currentWibDate() {
    final wib = DateTime.now().toUtc().add(const Duration(hours: 7));
    final y = wib.year.toString().padLeft(4, '0');
    final m = wib.month.toString().padLeft(2, '0');
    final d = wib.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  void start() {
    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      clockNotifier.value = DateTime.now();
    });
    _bootstrapCacheThenRefresh();
    startForegroundPolling();
  }

  void startForegroundPolling() {
    _isForeground = true;
    _foregroundRefreshTimer?.cancel();
    _foregroundRefreshTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (!_isForeground) return;
      tickForegroundMinute();
    });
  }

  void stopForegroundPolling() {
    _isForeground = false;
    _foregroundRefreshTimer?.cancel();
    _foregroundRefreshTimer = null;
  }

  Future<void> tickForegroundMinute() async {
    await Future.wait([
      loadWeather(),
      loadSocial(refresh: false),
    ]);
    // Berita hanya refresh otomatis saat tanggal WIB melewati 00:00
    final todayWib = currentWibDate();
    if (_lastNewsEditionDate != todayWib) {
      await loadNews(refresh: false);
    }
  }

  Future<void> _bootstrapCacheThenRefresh() async {
    final cachedSocial = await _repo.getCachedSocialStats();
    final cachedWeather = await _repo.getCachedWeather();
    _lastNewsEditionDate = await _repo.getLastNewsEditionDate();
    if (_social.isEmpty && cachedSocial.isNotEmpty) {
      _social = cachedSocial;
    }
    if (_weather == null && cachedWeather != null) {
      _weather = cachedWeather;
    }
    notifyListeners();
    await refreshAll();
  }

  Future<void> refreshAll({bool forceNetwork = false}) async {
    await _repo.syncRemoteConfig();
    await Future.wait([
      loadWeather(),
      loadSocial(refresh: forceNetwork),
      loadNews(refresh: forceNetwork),
    ]);
  }

  Future<void> loadWeather() async {
    _weatherLoading = true;
    _weatherError = null;
    notifyListeners();
    try {
      _weather = await _repo.getWeather();
    } catch (_) {
      _weatherError = _weather != null ? 'Offline (cache)' : 'Cuaca offline';
    } finally {
      _weatherLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadSocial({bool refresh = false}) async {
    _socialLoading = true;
    notifyListeners();
    try {
      _social = await _repo.getSocialStats(refresh: refresh);
      _socialOffline = false;
    } catch (_) {
      _socialOffline = true;
      final cached = await _repo.getCachedSocialStats();
      if (_social.isNotEmpty) {
        _social = _social.map((k, v) => MapEntry(k, v.copyWith(isOffline: true)));
      } else if (cached.isNotEmpty) {
        _social = cached.map((k, v) => MapEntry(k, v.copyWith(isOffline: true)));
      } else {
        final handles = await _repo.getSocialHandles();
        _social = {
          'tiktok': SocialStat(
            platform: 'tiktok',
            handle: handles.tiktok,
            followers: 0,
            label: 'Followers',
            source: 'offline',
            updatedAt: '',
            isOffline: true,
          ),
          'instagram': SocialStat(
            platform: 'instagram',
            handle: handles.instagram,
            followers: 0,
            label: 'Followers',
            source: 'offline',
            updatedAt: '',
            isOffline: true,
          ),
          'youtube': SocialStat(
            platform: 'youtube',
            handle: handles.youtube,
            followers: 0,
            label: 'Subscribers',
            source: 'offline',
            updatedAt: '',
            isOffline: true,
          ),
        };
      }
    } finally {
      _socialLoading = false;
      notifyListeners();
    }
  }

  Future<void> selectNewsCategory(String category) async {
    if (_selectedCategory == category) return;
    _selectedCategory = category;
    await loadNews();
  }

  Future<void> loadNews({bool refresh = false}) async {
    _newsLoading = true;
    _newsError = null;
    notifyListeners();
    try {
      _news = await _repo.getNews(category: _selectedCategory, refresh: refresh);
      final todayWib = currentWibDate();
      _lastNewsEditionDate = todayWib;
      await _repo.saveLastNewsEditionDate(todayWib);
    } catch (_) {
      _newsError = 'Berita butuh koneksi ke backend / internet.';
    } finally {
      _newsLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _foregroundRefreshTimer?.cancel();
    clockNotifier.dispose();
    super.dispose();
  }
}
