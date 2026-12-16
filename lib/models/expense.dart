class Expense {
  final int? id;
  final String description;
  final int amount;
  final DateTime date;

  const Expense({
    this.id,
    required this.description,
    required this.amount,
    required this.date,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'description': description,
      'amount': amount,
      'date': date.toIso8601String(),
    };
  }

  factory Expense.fromMap(Map<String, dynamic> map) {
    return Expense(
      id: map['id'] as int?,
      description: map['description'] as String,
      amount: map['amount'] as int,
      date: DateTime.parse(map['date'] as String),
    );
  }
}
