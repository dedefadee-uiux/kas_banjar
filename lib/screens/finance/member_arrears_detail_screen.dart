import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/kas_summaries.dart';
import '../../providers/kas_provider.dart';
import '../../services/formatters.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_controls.dart';
import '../../widgets/state_views.dart';
import '../../widgets/status_badge.dart';
import 'invoice_detail_screen.dart';

class MemberArrearsDetailScreen extends StatelessWidget {
  final int memberId;

  const MemberArrearsDetailScreen({super.key, required this.memberId});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<KasProvider>();
    final summary = provider.arrears
        .where((e) => e.member.id == memberId)
        .cast<MemberArrearsSummary?>()
        .firstOrNull;

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: const Text('Detail Tunggakan'),
      ),
      body: summary == null
          ? ListView(
              padding: const EdgeInsets.all(AppSpacing.screen),
              children: const [
                EmptyStateView(
                  icon: Icons.check_circle_outline_rounded,
                  message:
                      'Tidak ada tunggakan. Semua tagihan anggota ini sudah lunas.',
                ),
              ],
            )
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.screen),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        summary.member.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${summary.member.phone} • ${summary.unpaidCount} bulan belum lunas',
                        style: const TextStyle(
                          color: Color(0xFFBDBDC4),
                          fontSize: 12.5,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Total Tunggakan (termasuk denda)',
                        style: TextStyle(
                          color: Color(0xFF9C9CA4),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppFormatters.currency(summary.totalArrears),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.6,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.section),
                const Text(
                  'Daftar Tagihan Belum Lunas',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: summary.unpaidInvoices.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, idx) {
                    final item = summary.unpaidInvoices[idx];
                    final period = AppFormatters.monthYear(
                      item.invoice.year,
                      item.invoice.month,
                    );
                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.card),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  period,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              StatusBadge.fromInvoiceStatus(item.status),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _RowMetric(
                            'Iuran pokok',
                            AppFormatters.currency(item.invoice.amount),
                          ),
                          const SizedBox(height: 6),
                          _RowMetric(
                            'Denda (${item.penaltyPercent}%)',
                            AppFormatters.currency(item.penaltyAmount),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            child: Divider(),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Total Tagihan',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  Text(
                                    AppFormatters.currency(item.totalDue),
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                              ElevatedButton(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => InvoiceDetailScreen(
                                        invoiceId: item.invoice.id!,
                                      ),
                                    ),
                                  );
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.control,
                                    ),
                                  ),
                                ),
                                child: const Text('Lihat Tagihan'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
    );
  }
}

class _RowMetric extends StatelessWidget {
  final String label;
  final String value;

  const _RowMetric(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
