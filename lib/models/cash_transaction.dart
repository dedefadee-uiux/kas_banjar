enum TransactionType {
  income,
  expense;

  String get dbValue => name;

  String get label => this == income ? 'Pemasukan' : 'Pengeluaran';

  static TransactionType fromDb(String value) {
    return value == 'income'
        ? TransactionType.income
        : TransactionType.expense;
  }
}

class CashTransaction {
  final int? id;
  final TransactionType type;
  final int amount;
  final DateTime date;
  final String category;
  final String description;
  final int? invoiceId;

  const CashTransaction({
    this.id,
    required this.type,
    required this.amount,
    required this.date,
    required this.category,
    required this.description,
    this.invoiceId,
  });

  bool get isLinkedToInvoice => invoiceId != null;

  static const List<String> incomeCategories = [
    'Iuran anggota',
    'Sumbangan',
    'Dana kegiatan',
    'Lainnya',
  ];

  static const List<String> expenseCategories = [
    'Upacara',
    'Perlengkapan',
    'Operasional',
    'Konsumsi',
    'Lainnya',
  ];

  static List<String> categoriesFor(TransactionType type) {
    return type == TransactionType.income
        ? incomeCategories
        : expenseCategories;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.dbValue,
      'amount': amount,
      'date': date.toIso8601String(),
      'category': category,
      'description': description,
      'invoice_id': invoiceId,
    };
  }

  factory CashTransaction.fromMap(Map<String, dynamic> map) {
    return CashTransaction(
      id: map['id'] as int?,
      type: TransactionType.fromDb(map['type'] as String),
      amount: map['amount'] as int,
      date: DateTime.parse(map['date'] as String),
      category: map['category'] as String,
      description: map['description'] as String,
      invoiceId: map['invoice_id'] as int?,
    );
  }

  CashTransaction copyWith({
    int? id,
    TransactionType? type,
    int? amount,
    DateTime? date,
    String? category,
    String? description,
    int? invoiceId,
  }) {
    return CashTransaction(
      id: id ?? this.id,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      category: category ?? this.category,
      description: description ?? this.description,
      invoiceId: invoiceId ?? this.invoiceId,
    );
  }
}
