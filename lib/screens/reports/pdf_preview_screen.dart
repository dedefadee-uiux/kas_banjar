import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import '../../models/cash_transaction.dart';
import '../../models/kas_summaries.dart';
import '../../services/formatters.dart';
import '../../services/pdf_report_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_controls.dart';

class PdfPreviewScreen extends StatefulWidget {
  final MonthlyReportSummary report;

  const PdfPreviewScreen({super.key, required this.report});

  @override
  State<PdfPreviewScreen> createState() => _PdfPreviewScreenState();
}

class _PdfPreviewScreenState extends State<PdfPreviewScreen> {
  bool _exporting = false;

  Future<void> _exportPdf() async {
    setState(() => _exporting = true);
    try {
      final bytes =
          await PdfReportService.buildMonthlyReportPdf(widget.report);
      final filename =
          'laporan_kas_banjar_${widget.report.year}_${widget.report.month.toString().padLeft(2, '0')}.pdf';
      await Printing.sharePdf(bytes: bytes, filename: filename);
      if (!mounted) return;
      AppSnackbars.showSuccess(context, 'Laporan PDF berhasil dibuat');
    } catch (e) {
      if (!mounted) return;
      AppSnackbars.showError(context, 'Terjadi kesalahan saat ekspor PDF: $e');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final period = AppFormatters.monthYear(report.year, report.month);
    final docCode =
        'DOC-KB-${report.year}-${report.month.toString().padLeft(2, '0')}';

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: const Text('Pratinjau Laporan PDF'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.screen),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            docCode,
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            period,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Laporan Keuangan Kas Banjar',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Pertanggungjawaban Bendahara Banjar',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(AppRadius.control),
                        ),
                        child: Column(
                          children: [
                            _PaperRow(
                              'Saldo Awal',
                              AppFormatters.currency(report.openingBalance),
                            ),
                            const SizedBox(height: 7),
                            _PaperRow(
                              'Total Pemasukan',
                              AppFormatters.signedCurrency(
                                report.totalIncome,
                                isIncome: true,
                              ),
                              valueColor: AppColors.success,
                            ),
                            const SizedBox(height: 7),
                            _PaperRow(
                              'Total Pengeluaran',
                              AppFormatters.signedCurrency(
                                report.totalExpense,
                                isIncome: false,
                              ),
                              valueColor: AppColors.danger,
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 10),
                              child: Divider(),
                            ),
                            _PaperRow(
                              'Saldo Akhir',
                              AppFormatters.currency(report.closingBalance),
                              bold: true,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Rincian Transaksi',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (report.transactions.isEmpty)
                        const Text(
                          'Belum ada transaksi pada bulan ini.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        )
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: report.transactions.length,
                          separatorBuilder: (_, _) => const Divider(height: 14),
                          itemBuilder: (_, idx) {
                            final tx = report.transactions[idx];
                            final isIncome =
                                tx.type == TransactionType.income;
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        tx.description,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${AppFormatters.shortDate(tx.date)} • ${tx.category}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textSecondary,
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
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: isIncome
                                        ? AppColors.success
                                        : AppColors.danger,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Divider(),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Dicetak: ${AppFormatters.shortDate(DateTime.now())}',
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const Text(
                            'Ttd. Bendahara Banjar',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                8,
                AppSpacing.screen,
                AppSpacing.screen,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppPrimaryButton(
                    icon: Icons.download_rounded,
                    label: 'Simpan & Bagikan PDF',
                    onPressed: _exportPdf,
                    isLoading: _exporting,
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: AppColors.surface,
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(color: AppColors.border),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppRadius.control),
                        ),
                      ),
                      child: const Text(
                        'Kembali',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaperRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  final Color? valueColor;

  const _PaperRow(
    this.label,
    this.value, {
    this.bold = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: bold ? 14 : 12.5,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
            color: bold ? AppColors.textPrimary : AppColors.textSecondary,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: bold ? 15.5 : 13,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            color: valueColor ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
