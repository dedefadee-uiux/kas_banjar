import 'cash_transaction.dart';
import 'invoice.dart';
import 'member.dart';

enum InvoiceStatus {
  unpaid,
  late,
  paid;

  String get label {
    switch (this) {
      case InvoiceStatus.unpaid:
        return 'Belum Bayar';
      case InvoiceStatus.late:
        return 'Terlambat';
      case InvoiceStatus.paid:
        return 'Lunas';
    }
  }
}

class InvoiceBreakdown {
  final Invoice invoice;
  final Member member;
  final int monthsLate;
  final int penaltyPercent;
  final int penaltyAmount;
  final int totalDue;
  final InvoiceStatus status;

  const InvoiceBreakdown({
    required this.invoice,
    required this.member,
    required this.monthsLate,
    required this.penaltyPercent,
    required this.penaltyAmount,
    required this.totalDue,
    required this.status,
  });
}

class MemberArrearsSummary {
  final Member member;
  final List<InvoiceBreakdown> unpaidInvoices;
  final int totalArrears;
  final bool hasLate;

  const MemberArrearsSummary({
    required this.member,
    required this.unpaidInvoices,
    required this.totalArrears,
    required this.hasLate,
  });

  int get unpaidCount => unpaidInvoices.length;
}

class MonthlyCashFlowPoint {
  final int year;
  final int month;
  final int income;
  final int expense;

  const MonthlyCashFlowPoint({
    required this.year,
    required this.month,
    required this.income,
    required this.expense,
  });
}

class MonthlyReportSummary {
  final int year;
  final int month;
  final int openingBalance;
  final int totalIncome;
  final int totalExpense;
  final int closingBalance;
  final int totalInvoices;
  final int paidInvoices;
  final int unpaidInvoices;
  final List<CashTransaction> transactions;
  final List<MonthlyCashFlowPoint> cashFlowHistory;

  const MonthlyReportSummary({
    required this.year,
    required this.month,
    required this.openingBalance,
    required this.totalIncome,
    required this.totalExpense,
    required this.closingBalance,
    required this.totalInvoices,
    required this.paidInvoices,
    required this.unpaidInvoices,
    required this.transactions,
    this.cashFlowHistory = const [],
  });

  double get paymentProgress =>
      totalInvoices == 0 ? 0.0 : paidInvoices / totalInvoices;
}

class DashboardSummary {
  final int totalBalance;
  final int initialBalance;
  final bool isInitialBalanceConfigured;
  final int currentMonthIncome;
  final int currentMonthExpense;
  final int totalActiveMembers;
  final int totalInvoicesThisMonth;
  final int paidInvoicesThisMonth;
  final List<InvoiceBreakdown> unpaidInvoicesPreview;
  final List<CashTransaction> recentTransactions;

  const DashboardSummary({
    required this.totalBalance,
    required this.initialBalance,
    required this.isInitialBalanceConfigured,
    required this.currentMonthIncome,
    required this.currentMonthExpense,
    required this.totalActiveMembers,
    required this.totalInvoicesThisMonth,
    required this.paidInvoicesThisMonth,
    required this.unpaidInvoicesPreview,
    required this.recentTransactions,
  });

  double get paymentProgress => totalInvoicesThisMonth == 0
      ? 0.0
      : paidInvoicesThisMonth / totalInvoicesThisMonth;

  int get paymentPercent => (paymentProgress * 100).round();
}
