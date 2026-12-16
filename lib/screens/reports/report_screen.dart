import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/cash_transaction.dart';
import '../../models/kas_summaries.dart';
import '../../providers/kas_provider.dart';
import '../../services/formatters.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_cards.dart';
import '../../widgets/app_controls.dart';
import '../../widgets/state_views.dart';
import 'pdf_preview_screen.dart';

class ReportScreen extends StatelessWidget {
  const ReportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<KasProvider>();
    final report = provider.monthlyReport;

    return Scaffold(
      body: SafeArea(
        child: provider.isLoading && report == null
            ? const Padding(
                padding: EdgeInsets.all(AppSpacing.screen),
                child: LoadingListSkeleton(itemCount: 5),
              )
            : provider.errorMessage != null && report == null
                ? ErrorStateView(
                    message: provider.errorMessage!,
                    onRetry: provider.refreshAll,
                  )
                : report == null
                    ? const SizedBox.shrink()
                    : RefreshIndicator(
                        onRefresh: provider.refreshAll,
                        child: ListView(
                          padding: const EdgeInsets.all(AppSpacing.screen),
                          children: [
                            Row(
                              children: [
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Laporan Keuangan',
                                        style: TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textPrimary,
                                          letterSpacing: -0.4,
                                        ),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        'Rekapitulasi kas bulanan banjar',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                MonthYearPicker(
                                  year: provider.selectedYear,
                                  month: provider.selectedMonth,
                                  onChanged: provider.setPeriod,
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            _ReportSummaryCard(report: report),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: SummaryMetricCard(
                                    label: 'Pemasukan',
                                    value: AppFormatters.signedCurrency(
                                      report.totalIncome,
                                      isIncome: true,
                                    ),
                                    subtitle:
                                        '${report.transactions.where((t) => t.type == TransactionType.income).length} transaksi masuk',
                                    icon: Icons.arrow_downward_rounded,
                                    accentColor: AppColors.success,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: SummaryMetricCard(
                                    label: 'Pengeluaran',
                                    value: AppFormatters.signedCurrency(
                                      report.totalExpense,
                                      isIncome: false,
                                    ),
                                    subtitle:
                                        '${report.transactions.where((t) => t.type == TransactionType.expense).length} transaksi keluar',
                                    icon: Icons.arrow_upward_rounded,
                                    accentColor: AppColors.danger,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            _MonthlyCashFlowBarChart(
                              points: report.cashFlowHistory,
                              selectedYear: report.year,
                              selectedMonth: report.month,
                            ),
                            const SizedBox(height: AppSpacing.section),
                            Text(
                              'Rincian Transaksi ${AppFormatters.monthName(report.month)}',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            if (report.transactions.isEmpty)
                              const EmptyStateView(
                                icon: Icons.receipt_outlined,
                                message: 'Belum ada transaksi pada bulan ini.',
                              )
                            else
                              Container(
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.card),
                                ),
                                child: ListView.separated(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: report.transactions.length,
                                  separatorBuilder: (_, _) => const Divider(
                                    indent: 16,
                                    endIndent: 16,
                                  ),
                                  itemBuilder: (_, idx) {
                                    final tx = report.transactions[idx];
                                    final isIncome =
                                        tx.type == TransactionType.income;
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 13,
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  tx.description,
                                                  style: const TextStyle(
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w700,
                                                    color:
                                                        AppColors.textPrimary,
                                                  ),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  '${tx.category} • ${AppFormatters.shortDate(tx.date)}',
                                                  style: const TextStyle(
                                                    fontSize: 11.5,
                                                    color:
                                                        AppColors.textSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Text(
                                            AppFormatters.signedCurrency(
                                              tx.amount,
                                              isIncome: isIncome,
                                            ),
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700,
                                              color: isIncome
                                                  ? AppColors.success
                                                  : AppColors.danger,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ),
                            const SizedBox(height: 18),
                            AppPrimaryButton(
                              icon: Icons.picture_as_pdf_outlined,
                              label: 'Ekspor PDF',
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        PdfPreviewScreen(report: report),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
      ),
    );
  }
}

class _ReportSummaryCard extends StatelessWidget {
  final MonthlyReportSummary report;

  const _ReportSummaryCard({required this.report});

  @override
  Widget build(BuildContext context) {
    final period = AppFormatters.monthYear(report.year, report.month);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Saldo Akhir ($period)',
                  style: const TextStyle(
                    color: Color(0xFFB5B5BE),
                    fontSize: 12,
                  ),
                ),
              ),
              Text(
                'Awal: ${AppFormatters.currency(report.openingBalance)}',
                style: const TextStyle(
                  color: Color(0xFFB5B5BE),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              AppFormatters.currency(report.closingBalance),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 30,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.7,
              ),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Saldo awal + pemasukan − pengeluaran',
            style: TextStyle(
              color: Color(0xFF8E8E96),
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthlyCashFlowBarChart extends StatelessWidget {
  final List<MonthlyCashFlowPoint> points;
  final int selectedYear;
  final int selectedMonth;

  const _MonthlyCashFlowBarChart({
    required this.points,
    required this.selectedYear,
    required this.selectedMonth,
  });

  @override
  Widget build(BuildContext context) {
    final maxValue = points.fold<int>(0, (prev, p) {
      final high = math.max(p.income, p.expense);
      return high > prev ? high : prev;
    });

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Arus Kas Bulanan',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Pemasukan vs Pengeluaran',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              _LegendDot(color: AppColors.primary, label: 'Masuk'),
              SizedBox(width: 10),
              _LegendDot(color: Color(0xFFD9D9DF), label: 'Keluar'),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 120,
            child: points.isEmpty
                ? const Center(
                    child: Text(
                      'Belum ada data grafik',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: points.map((p) {
                      final isSelected =
                          p.year == selectedYear && p.month == selectedMonth;
                      final incomeRatio =
                          maxValue == 0 ? 0.08 : math.max(0.08, p.income / maxValue);
                      final expenseRatio =
                          maxValue == 0 ? 0.08 : math.max(0.08, p.expense / maxValue);

                      return Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  _VerticalBar(
                                    ratio: incomeRatio,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 4),
                                  _VerticalBar(
                                    ratio: expenseRatio,
                                    color: const Color(0xFFD9D9DF),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              AppFormatters.shortMonthNames[p.month - 1],
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: isSelected
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                                color: isSelected
                                    ? AppColors.textPrimary
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
          ),
        ],
      ),
    );
  }
}

class _VerticalBar extends StatelessWidget {
  final double ratio;
  final Color color;

  const _VerticalBar({required this.ratio, required this.color});

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      heightFactor: ratio.clamp(0.08, 1.0),
      alignment: Alignment.bottomCenter,
      child: Container(
        width: 10,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
