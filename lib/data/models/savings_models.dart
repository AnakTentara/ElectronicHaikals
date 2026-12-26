class SavingsGoal {
  const SavingsGoal({
    required this.id,
    required this.title,
    required this.category,
    required this.targetAmount,
    required this.currentAmount,
    required this.icon,
    required this.colorHex,
    this.completed = false,
    this.completedAt,
    this.completionNote = '',
    required this.updatedAt,
    this.deleted = false,
  });

  final String id;
  final String title;
  final String category;
  final int targetAmount;
  final int currentAmount;
  final String icon;
  final String colorHex;
  final bool completed;
  final String? completedAt;
  final String completionNote;
  final String updatedAt;
  final bool deleted;

  double get progress {
    if (completed) return 1.0;
    if (targetAmount <= 0) return 0.0;
    return (currentAmount / targetAmount).clamp(0.0, 1.0);
  }

  int get remainingToTarget =>
      targetAmount <= 0 ? 0 : (targetAmount - currentAmount).clamp(0, 1 << 60);

  bool get isTargetReached => targetAmount > 0 && currentAmount >= targetAmount;
  bool get isReadyToComplete => !completed && isTargetReached;

  SavingsGoal copyWith({
    String? title,
    String? category,
    int? targetAmount,
    int? currentAmount,
    String? icon,
    String? colorHex,
    bool? completed,
    String? completedAt,
    String? completionNote,
    String? updatedAt,
    bool? deleted,
  }) {
    return SavingsGoal(
      id: id,
      title: title ?? this.title,
      category: category ?? this.category,
      targetAmount: targetAmount ?? this.targetAmount,
      currentAmount: currentAmount ?? this.currentAmount,
      icon: icon ?? this.icon,
      colorHex: colorHex ?? this.colorHex,
      completed: completed ?? this.completed,
      completedAt: completedAt ?? this.completedAt,
      completionNote: completionNote ?? this.completionNote,
      updatedAt: updatedAt ?? this.updatedAt,
      deleted: deleted ?? this.deleted,
    );
  }

  factory SavingsGoal.fromJson(Map<String, dynamic> json) {
    return SavingsGoal(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Tabungan',
      category: json['category']?.toString() ?? 'General',
      targetAmount: (json['targetAmount'] as num?)?.toInt() ?? 0,
      currentAmount: (json['currentAmount'] as num?)?.toInt() ?? 0,
      icon: json['icon']?.toString() ?? 'wallet',
      colorHex: json['colorHex']?.toString() ?? '#3B82F6',
      completed: json['completed'] == true || json['completed'] == 1,
      completedAt: json['completedAt']?.toString(),
      completionNote: json['completionNote']?.toString() ?? '',
      updatedAt: json['updatedAt']?.toString() ?? DateTime.now().toIso8601String(),
      deleted: json['deleted'] == true || json['deleted'] == 1,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'targetAmount': targetAmount,
        'currentAmount': currentAmount,
        'icon': icon,
        'colorHex': colorHex,
        'completed': completed,
        'completedAt': completedAt,
        'completionNote': completionNote,
        'updatedAt': updatedAt,
        'deleted': deleted,
      };
}

class SavingsTransaction {
  const SavingsTransaction({
    required this.id,
    required this.goalId,
    required this.amount,
    required this.type,
    required this.note,
    required this.createdAt,
    required this.updatedAt,
    this.deleted = false,
  });

  final String id;
  final String goalId;
  final int amount;
  final String type; // 'deposit' | 'withdraw'
  final String note;
  final String createdAt;
  final String updatedAt;
  final bool deleted;

  factory SavingsTransaction.fromJson(Map<String, dynamic> json) {
    return SavingsTransaction(
      id: json['id']?.toString() ?? '',
      goalId: json['goalId']?.toString() ?? '',
      amount: (json['amount'] as num?)?.toInt() ?? 0,
      type: json['type']?.toString() ?? 'deposit',
      note: json['note']?.toString() ?? '',
      createdAt: json['createdAt']?.toString() ?? DateTime.now().toIso8601String(),
      updatedAt: json['updatedAt']?.toString() ?? DateTime.now().toIso8601String(),
      deleted: json['deleted'] == true || json['deleted'] == 1,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'goalId': goalId,
        'amount': amount,
        'type': type,
        'note': note,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'deleted': deleted,
      };
}
