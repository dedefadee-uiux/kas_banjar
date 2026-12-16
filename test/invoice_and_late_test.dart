import 'package:flutter_test/flutter_test.dart';
import 'package:kas_banjar/models/expense.dart';
import 'package:kas_banjar/models/invoice.dart';
import 'package:kas_banjar/services/fee_calculator.dart';

void main() {
  group('FeeCalculator.monthsLate', () {
    test('dibayar di bulan yang sama = 0 bulan', () {
      expect(
        FeeCalculator.monthsLate(
            invoiceYear: 2026, invoiceMonth: 12, asOf: DateTime(2026, 12, 8)),
        0,
      );
    });

    test('September dilihat Desember = 3 bulan', () {
      expect(
        FeeCalculator.monthsLate(
            invoiceYear: 2026, invoiceMonth: 9, asOf: DateTime(2026, 12, 8)),
        3,
      );
    });

    test('melewati pergantian tahun: Nov 2025 -> Des 2026 = 13 bulan', () {
      expect(
        FeeCalculator.monthsLate(
            invoiceYear: 2025, invoiceMonth: 11, asOf: DateTime(2026, 12, 8)),
        13,
      );
    });

    test('tagihan bulan depan tidak dianggap terlambat', () {
      expect(
        FeeCalculator.monthsLate(
            invoiceYear: 2027, invoiceMonth: 1, asOf: DateTime(2026, 12, 8)),
        0,
      );
    });
  });

  group('Invoice', () {
    test('tagihan baru belum lunas', () {
      const invoice =
          Invoice(memberId: 1, year: 2026, month: 9, amount: 20000);
      expect(invoice.isPaid, false);
    });

    test('fromMap(toMap()) untuk tagihan yang sudah dibayar', () {
      final paid = Invoice(
        id: 5,
        memberId: 1,
        year: 2026,
        month: 9,
        amount: 20000,
        paidAt: DateTime(2026, 12, 8),
        amountPaid: 23000,
      );
      final result = Invoice.fromMap(paid.toMap());
      expect(result.isPaid, true);
      expect(result.amountPaid, 23000);
      expect(result.paidAt, DateTime(2026, 12, 8));
    });
  });

  group('Expense', () {
    test('fromMap(toMap()) mengembalikan data yang sama', () {
      final expense = Expense(
        id: 1,
        description: 'Beli perlengkapan upacara',
        amount: 150000,
        date: DateTime(2026, 12, 1),
      );
      final result = Expense.fromMap(expense.toMap());
      expect(result.description, 'Beli perlengkapan upacara');
      expect(result.amount, 150000);
      expect(result.date, DateTime(2026, 12, 1));
    });
  });
}