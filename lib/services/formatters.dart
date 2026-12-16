class AppFormatters {
  static const List<String> monthNames = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> shortMonthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static String monthName(int month) {
    if (month < 1 || month > 12) return '';
    return monthNames[month - 1];
  }

  static String monthYear(int year, int month) {
    return '${monthName(month)} $year';
  }

  static String shortDate(DateTime date) {
    final m = shortMonthNames[date.month - 1];
    return '${date.day} $m ${date.year}';
  }

  static String fullDate(DateTime date) {
    final m = monthNames[date.month - 1];
    return '${date.day} $m ${date.year}';
  }

  static String currency(int amount) {
    final isNegative = amount < 0;
    final digits = amount.abs().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      final posFromEnd = digits.length - i;
      buffer.write(digits[i]);
      if (posFromEnd > 1 && posFromEnd % 3 == 1) {
        buffer.write('.');
      }
    }
    return isNegative ? '-Rp$buffer' : 'Rp$buffer';
  }

  static String signedCurrency(int amount, {required bool isIncome}) {
    final prefix = isIncome ? '+' : '−';
    return '$prefix${currency(amount.abs())}';
  }

  static String initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }
}
