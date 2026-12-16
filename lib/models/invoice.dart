class Invoice {
  final int? id;
  final int memberId;
  final int year;
  final int month; // 1-12
  final int amount; // iuran pokok saat tagihan dibuat
  final DateTime? paidAt; // null = belum dibayar
  final int? amountPaid; // total yang dibayar (iuran + denda)

  const Invoice({
    this.id,
    required this.memberId,
    required this.year,
    required this.month,
    required this.amount,
    this.paidAt,
    this.amountPaid,
  });

  bool get isPaid => paidAt != null;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'member_id': memberId,
      'year': year,
      'month': month,
      'amount': amount,
      'paid_at': paidAt?.toIso8601String(),
      'amount_paid': amountPaid,
    };
  }

  factory Invoice.fromMap(Map<String, dynamic> map) {
    final paid = map['paid_at'] as String?;
    return Invoice(
      id: map['id'] as int?,
      memberId: map['member_id'] as int,
      year: map['year'] as int,
      month: map['month'] as int,
      amount: map['amount'] as int,
      paidAt: paid == null ? null : DateTime.parse(paid),
      amountPaid: map['amount_paid'] as int?,
    );
  }

  Invoice copyWith({DateTime? paidAt, int? amountPaid}) {
    return Invoice(
      id: id,
      memberId: memberId,
      year: year,
      month: month,
      amount: amount,
      paidAt: paidAt ?? this.paidAt,
      amountPaid: amountPaid ?? this.amountPaid,
    );
  }
}