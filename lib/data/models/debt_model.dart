class DebtEntry {
  const DebtEntry({
    required this.id,
    required this.personName,
    required this.direction,
    required this.amount,
    required this.paidAmount,
    required this.note,
    this.dueDate,
    this.settled = false,
    required this.createdAt,
    required this.updatedAt,
    this.deleted = false,
  });

  final String id;
  final String personName;
  /// 'i_owe' = Hutangku (self minjem) | 'owed_to_me' = Piutangku (orang minjem)
  final String direction;
  final int amount;
  final int paidAmount;
  final String note;
  final String? dueDate;
  final bool settled;
  final String createdAt;
  final String updatedAt;
  final bool deleted;

  int get remainingAmount => (amount - paidAmount).clamp(0, amount);
  bool get isOwedToMe => direction == 'owed_to_me';

  DebtEntry copyWith({
    String? personName,
    String? direction,
    int? amount,
    int? paidAmount,
    String? note,
    String? dueDate,
    bool? settled,
    String? updatedAt,
    bool? deleted,
  }) {
    return DebtEntry(
      id: id,
      personName: personName ?? this.personName,
      direction: direction ?? this.direction,
      amount: amount ?? this.amount,
      paidAmount: paidAmount ?? this.paidAmount,
      note: note ?? this.note,
      dueDate: dueDate ?? this.dueDate,
      settled: settled ?? this.settled,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deleted: deleted ?? this.deleted,
    );
  }

  factory DebtEntry.fromJson(Map<String, dynamic> json) {
    return DebtEntry(
      id: json['id']?.toString() ?? '',
      personName: json['personName']?.toString() ?? 'Anonim',
      direction: json['direction']?.toString() ?? 'owed_to_me',
      amount: (json['amount'] as num?)?.toInt() ?? 0,
      paidAmount: (json['paidAmount'] as num?)?.toInt() ?? 0,
      note: json['note']?.toString() ?? '',
      dueDate: json['dueDate']?.toString(),
      settled: json['settled'] == true || json['settled'] == 1,
      createdAt: json['createdAt']?.toString() ?? DateTime.now().toIso8601String(),
      updatedAt: json['updatedAt']?.toString() ?? DateTime.now().toIso8601String(),
      deleted: json['deleted'] == true || json['deleted'] == 1,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'personName': personName,
        'direction': direction,
        'amount': amount,
        'paidAmount': paidAmount,
        'note': note,
        'dueDate': dueDate,
        'settled': settled,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'deleted': deleted,
      };
}
