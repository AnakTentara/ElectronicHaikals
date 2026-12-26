import 'package:uuid/uuid.dart';
import 'package:e_haikals/data/models/reminder_model.dart';
import 'package:e_haikals/data/services/android_device_service.dart';
import 'package:e_haikals/data/services/backend_api_service.dart';
import 'package:e_haikals/data/services/local_db_service.dart';

class EssentialsRepository {
  EssentialsRepository({
    required LocalDbService localDb,
    required BackendApiService api,
    required AndroidDeviceService deviceService,
  })  : _localDb = localDb,
        _api = api,
        _deviceService = deviceService;

  final LocalDbService _localDb;
  final BackendApiService _api;
  final AndroidDeviceService _deviceService;
  final Uuid _uuid = const Uuid();

  Future<List<EssentialReminder>> getReminders() => _localDb.getAllReminders();

  Future<EssentialReminder> saveReminder({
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
    final now = DateTime.now().toIso8601String();
    final item = EssentialReminder(
      id: id ?? _uuid.v4(),
      title: title.trim(),
      note: note.trim(),
      kind: kind,
      dueAt: dueAt?.toIso8601String(),
      repeatRule: repeatRule,
      priority: priority,
      completed: completed,
      soundEnabled: soundEnabled,
      createdAt: createdAt ?? now,
      updatedAt: now,
    );
    await _localDb.upsertReminder(item);
    await _syncNativeScheduleForItem(item);
    _syncQuietly();
    return item;
  }

  Future<void> toggleCompleted(EssentialReminder item) async {
    final nextCompleted = !item.completed;
    final updated = item.copyWith(
      completed: nextCompleted,
      updatedAt: DateTime.now().toIso8601String(),
    );
    await _localDb.upsertReminder(updated);
    await _syncNativeScheduleForItem(updated);
    _syncQuietly();
  }

  Future<void> deleteReminder(EssentialReminder item) async {
    await _deviceService.cancelReminderAlarm(item.id);
    await _localDb.upsertReminder(
      item.copyWith(deleted: true, updatedAt: DateTime.now().toIso8601String()),
    );
    _syncQuietly();
  }

  Future<void> syncAll() async {
    final all = await _localDb.getAllReminders(includeDeleted: true);
    final merged = await _api.syncAll({
      'reminders': all.map((e) => e.toJson()).toList(),
    });
    for (final raw in (merged['reminders'] as List<dynamic>? ?? const [])) {
      if (raw is Map<String, dynamic>) {
        final item = EssentialReminder.fromJson(raw);
        await _localDb.upsertReminder(item);
        await _syncNativeScheduleForItem(item);
      }
    }
  }

  Future<void> rescheduleAllActive() async {
    final list = await _localDb.getAllReminders();
    for (final item in list) {
      await _syncNativeScheduleForItem(item);
    }
  }

  Future<void> _syncNativeScheduleForItem(EssentialReminder item) async {
    if (item.deleted || item.completed) {
      await _deviceService.cancelReminderAlarm(item.id);
      return;
    }
    final dt = item.dueDateTime;
    if (dt == null) {
      await _deviceService.cancelReminderAlarm(item.id);
      return;
    }

    var target = dt;
    final now = DateTime.now();
    if (!target.isAfter(now)) {
      if (item.repeatRule == 'daily' || item.repeatRule == 'weekdays') {
        while (!target.isAfter(now)) {
          target = target.add(const Duration(days: 1));
          if (item.repeatRule == 'weekdays') {
            while (target.weekday == DateTime.saturday || target.weekday == DateTime.sunday) {
              target = target.add(const Duration(days: 1));
            }
          }
        }
      } else {
        return;
      }
    }

    await _deviceService.scheduleReminderAlarm(
      id: item.id,
      title: item.isAlarm ? 'Alarm: ${item.title}' : item.title,
      body: item.note.isNotEmpty
          ? item.note
          : (item.isAlarm ? 'Ketuk untuk membuka E-Haikal\'s!' : 'Pengingat jadwal To-Do kamu'),
      triggerAtMs: target.millisecondsSinceEpoch,
      repeatRule: item.repeatRule,
      isAlarm: item.isAlarm,
      soundEnabled: item.soundEnabled,
    );
  }

  void _syncQuietly() {
    syncAll().catchError((_) {});
  }
}
