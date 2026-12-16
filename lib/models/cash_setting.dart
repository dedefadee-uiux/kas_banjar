class CashSetting {
  final int id;
  final int initialBalance;
  final DateTime effectiveDate;
  final DateTime updatedAt;

  const CashSetting({
    this.id = 1,
    required this.initialBalance,
    required this.effectiveDate,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'initial_balance': initialBalance,
      'effective_date': effectiveDate.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory CashSetting.fromMap(Map<String, dynamic> map) {
    return CashSetting(
      id: (map['id'] as int?) ?? 1,
      initialBalance: map['initial_balance'] as int,
      effectiveDate: DateTime.parse(map['effective_date'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  CashSetting copyWith({
    int? initialBalance,
    DateTime? effectiveDate,
    DateTime? updatedAt,
  }) {
    return CashSetting(
      id: id,
      initialBalance: initialBalance ?? this.initialBalance,
      effectiveDate: effectiveDate ?? this.effectiveDate,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
