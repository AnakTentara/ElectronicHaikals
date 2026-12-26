import 'package:flutter/foundation.dart';
import 'package:e_haikals/data/models/reminder_model.dart';
import 'package:e_haikals/data/repositories/essentials_repository.dart';
import 'package:e_haikals/data/services/android_device_service.dart';

class EssentialsViewModel extends ChangeNotifier {
  EssentialsViewModel({
    required EssentialsRepository repository,
    required AndroidDeviceService deviceService,
  })  : _repo = repository,
        _deviceService = deviceService;

  final EssentialsRepository _repo;
  final AndroidDeviceService _deviceService;

  List<EssentialReminder> _items = const [];
  List<EssentialReminder> get items => _items;

  bool _notifGranted = true;
  bool get notifGranted => _notifGranted;

  bool _exactAlarmGranted = true;
  bool get exactAlarmGranted => _exactAlarmGranted;

  bool _loading = false;
  bool get loading => _loading;

  List<EssentialReminder> get activeItems => _items.where((e) => !e.completed).toList();
  List<EssentialReminder> get completedItems => _items.where((e) => e.completed).toList();

  List<EssentialReminder> itemsForKind(String kind, {bool includeCompleted = true}) {
    return _items.where((e) {
      if (!includeCompleted && e.completed) return false;
      if (kind == 'all') return true;
      return e.kind == kind;
    }).toList();
  }

  int get pendingTodoCount => activeItems.where((e) => e.isTodo).length;
  int get activeReminderCount => activeItems.where((e) => e.isReminder).length;
  int get activeAlarmCount => activeItems.where((e) => e.isAlarm).length;

  EssentialReminder? get nextScheduledItem {
    final now = DateTime.now();
    final scheduled = activeItems.where((e) {
      final dt = e.dueDateTime;
      return dt != null && (dt.isAfter(now) || e.repeatRule != 'none');
    }).toList();
    if (scheduled.isEmpty) return null;
    scheduled.sort((a, b) => a.dueDateTime!.compareTo(b.dueDateTime!));
    return scheduled.first;
  }

  Future<void> init() async {
    await loadLocal();
    await refreshPermissions();
    await _repo.rescheduleAllActive();
  }

  Future<void> loadLocal() async {
    _loading = true;
    notifyListeners();
    try {
      _items = await _repo.getReminders();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> syncNow() async {
    try {
      await _repo.syncAll();
    } catch (_) {}
    await loadLocal();
    await refreshPermissions();
  }

  Future<void> refreshPermissions() async {
    _notifGranted = await _deviceService.hasNotificationPermission();
    _exactAlarmGranted = await _deviceService.canScheduleExactAlarms();
    notifyListeners();
  }

  Future<bool> requestNotificationPermission() async {
    final granted = await _deviceService.requestNotificationPermission();
    await refreshPermissions();
    return granted;
  }

  Future<void> openExactAlarmSettings() async {
    await _deviceService.openExactAlarmSettings();
  }

  Future<void> addOrUpdate({
    String? id,
    required String title,
    String note = '',
    String kind = 'todo',
    DateTime? dueAt,
    String repeatRule = 'none',
    String priority = 'normal',
    bool completed = false,
    bool soundEnabled = true,
    String? createdAt,
  }) async {
    await _repo.saveReminder(
      id: id,
      title: title,
      note: note,
      kind: kind,
      dueAt: dueAt,
      repeatRule: repeatRule,
      priority: priority,
      completed: completed,
      soundEnabled: soundEnabled,
      createdAt: createdAt,
    );
    await loadLocal();
  }

  Future<void> toggleCompleted(EssentialReminder item) async {
    await _repo.toggleCompleted(item);
    await loadLocal();
  }

  Future<void> deleteItem(EssentialReminder item) async {
    await _repo.deleteReminder(item);
    await loadLocal();
  }

  Future<bool> sendTestNotification({bool asAlarm = false}) async {
    if (!_notifGranted) {
      await requestNotificationPermission();
    }
    return _deviceService.showInstantNotification(
      id: 'test-${DateTime.now().millisecondsSinceEpoch}',
      title: asAlarm ? 'Test Alarm E-Haikal\'s!' : 'Push Notifikasi E-Haikal\'s!',
      body: asAlarm
          ? 'Alarm & pengingat siap berbunyi tepat waktu.'
          : 'Pengingat To-Do & push notification aktif berjalan.',
      isAlarm: asAlarm,
    );
  }

  Future<void> stopActiveAlarm() => _deviceService.stopActiveAlarm();
}
