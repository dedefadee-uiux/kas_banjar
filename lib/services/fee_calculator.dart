import '../models/invoice.dart';
import '../models/kas_summaries.dart';
import '../models/member.dart';

class FeeCalculator {
  /// Iuran per bulan dalam rupiah.
  static const int monthlyFee = 20000;

  /// Denda per bulan terlambat, dalam persen dari iuran.
  static const int penaltyPercentPerMonth = 5;

  /// Batas maksimal denda, dalam persen.
  static const int maxPenaltyPercent = 50;

  /// Persentase denda untuk [monthsLate] bulan terlambat.
  static int penaltyPercent(int monthsLate) {
    if (monthsLate <= 0) return 0;
    final percent = monthsLate * penaltyPercentPerMonth;
    return percent > maxPenaltyPercent ? maxPenaltyPercent : percent;
  }

  /// Nominal denda dalam rupiah.
  static int penaltyAmount(int monthsLate, {int baseAmount = monthlyFee}) {
    return baseAmount * penaltyPercent(monthsLate) ~/ 100;
  }

  /// Total yang harus dibayar = iuran + denda.
  static int totalDue(int monthsLate, {int baseAmount = monthlyFee}) {
    return baseAmount + penaltyAmount(monthsLate, baseAmount: baseAmount);
  }

  /// Berapa bulan tagihan [invoiceMonth]/[invoiceYear] terlambat
  /// jika dihitung pada tanggal [asOf].
  static int monthsLate({
    required int invoiceYear,
    required int invoiceMonth,
    required DateTime asOf,
  }) {
    final diff =
        (asOf.year * 12 + asOf.month) - (invoiceYear * 12 + invoiceMonth);
    return diff < 0 ? 0 : diff;
  }

  /// Menghitung rincian tagihan lengkap (status, denda, dan total) dari model Invoice.
  static InvoiceBreakdown breakdown({
    required Invoice invoice,
    required Member member,
    DateTime? asOf,
  }) {
    final effectiveDate = invoice.isPaid
        ? invoice.paidAt!
        : (asOf ?? DateTime.now());
    final lateMonths = monthsLate(
      invoiceYear: invoice.year,
      invoiceMonth: invoice.month,
      asOf: effectiveDate,
    );
    final pct = penaltyPercent(lateMonths);
    final penalty = penaltyAmount(lateMonths, baseAmount: invoice.amount);
    final due = invoice.isPaid
        ? (invoice.amountPaid ?? (invoice.amount + penalty))
        : (invoice.amount + penalty);

    final InvoiceStatus status;
    if (invoice.isPaid) {
      status = InvoiceStatus.paid;
    } else if (lateMonths > 0) {
      status = InvoiceStatus.late;
    } else {
      status = InvoiceStatus.unpaid;
    }

    return InvoiceBreakdown(
      invoice: invoice,
      member: member,
      monthsLate: lateMonths,
      penaltyPercent: pct,
      penaltyAmount: penalty,
      totalDue: due,
      status: status,
    );
  }
}
