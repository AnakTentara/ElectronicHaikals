class EssentialReminder {
  const EssentialReminder({
    required this.id,
    required this.title,
    this.note = '',
    this.kind = 'todo', // 'todo' | 'reminder' | 'alarm'
    this.dueAt,
    this.repeatRule = 'none', // 'none' | 'daily' | 'weekdays'
    this.priority = 'normal', // 'low' | 'normal' | 'high'
    this.completed = false,
    this.soundEnabled = true,
    required this.createdAt,
    required this.updatedAt,
    this.deleted = false,
  });

  final String id;
  final String title;
  final String note;
  final String kind;
  final String? dueAt;
  final String repeatRule;
  final String priority;
  final bool completed;
  final bool soundEnabled;
  final String createdAt;
  final String updatedAt;
  final bool deleted;

  bool get isAlarm => kind == 'alarm';
  bool get isReminder => kind == 'reminder';
  bool get isTodo => kind == 'todo';

  DateTime? get dueDateTime => dueAt != null && dueAt!.isNotEmpty ? DateTime.tryParse(dueAt!) : null;

  bool get isOverdue {
    if (completed) return false;
    final dt = dueDateTime;
    return dt != null && dt.isBefore(DateTime.now()) && repeatRule == 'none';
  }

  EssentialReminder copyWith({
    String? title,
    String? note,
    String? kind,
    String? dueAt,
    bool clearDueAt = false,
    String? repeatRule,
    String? priority,
    bool? completed,
    bool? soundEnabled,
    String? updatedAt,
    bool? deleted,
  }) {
    return EssentialReminder(
      id: id,
      title: title ?? this.title,
      note: note ?? this.note,
      kind: kind ?? this.kind,
      dueAt: clearDueAt ? null : (dueAt ?? this.dueAt),
      repeatRule: repeatRule ?? this.repeatRule,
      priority: priority ?? this.priority,
      completed: completed ?? this.completed,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deleted: deleted ?? this.deleted,
    );
  }

  factory EssentialReminder.fromJson(Map<String, dynamic> json) {
    return EssentialReminder(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Tugas',
      note: json['note']?.toString() ?? '',
      kind: json['kind']?.toString() ?? 'todo',
      dueAt: json['dueAt']?.toString(),
      repeatRule: json['repeatRule']?.toString() ?? 'none',
      priority: json['priority']?.toString() ?? 'normal',
      completed: json['completed'] == true || json['completed'] == 1,
      soundEnabled: json['soundEnabled'] != false && json['soundEnabled'] != 0,
      createdAt: json['createdAt']?.toString() ?? DateTime.now().toIso8601String(),
      updatedAt: json['updatedAt']?.toString() ?? DateTime.now().toIso8601String(),
      deleted: json['deleted'] == true || json['deleted'] == 1,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'note': note,
        'kind': kind,
        'dueAt': dueAt,
        'repeatRule': repeatRule,
        'priority': priority,
        'completed': completed,
        'soundEnabled': soundEnabled,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'deleted': deleted,
      };
}
