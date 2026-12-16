import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/kas_summaries.dart';
import '../../providers/kas_provider.dart';
import '../../services/fee_calculator.dart';
import '../../services/formatters.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_controls.dart';
import '../../widgets/state_views.dart';
import '../../widgets/status_badge.dart';
import 'invoice_detail_screen.dart';

enum _InvoiceFilter { all, unpaid, late, paid }

class InvoicesTabView extends StatefulWidget {
  const InvoicesTabView({super.key});

  @override
  State<InvoicesTabView> createState() => _InvoicesTabViewState();
}

class _InvoicesTabViewState extends State<InvoicesTabView> {
  final _searchController = TextEditingController();
  String _query = '';
  _InvoiceFilter _filter = _InvoiceFilter.all;
  bool _generating = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _ensureInvoices() async {
    setState(() => _generating = true);
    try {
      final created =
          await context.read<KasProvider>().ensureInvoicesForSelectedPeriod();
      if (!mounted) return;
      final message = created > 0
          ? '$created tagihan baru dibuat untuk periode ini'
          : 'Semua anggota aktif sudah memiliki tagihan pada periode ini';
      AppSnackbars.showSuccess(context, message);
    } catch (e) {
      if (!mounted) return;
      AppSnackbars.showError(context, 'Gagal memperbarui tagihan: $e');
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  List<InvoiceBreakdown> _filtered(List<InvoiceBreakdown> list) {
    return list.where((item) {
      switch (_filter) {
        case _InvoiceFilter.all:
          break;
        case _InvoiceFilter.unpaid:
          if (item.status != InvoiceStatus.unpaid) return false;
        case _InvoiceFilter.late:
          if (item.status != InvoiceStatus.late) return false;
        case _InvoiceFilter.paid:
          if (item.status != InvoiceStatus.paid) return false;
      }
      if (_query.trim().isNotEmpty) {
        return item.member.name
            .toLowerCase()
            .contains(_query.trim().toLowerCase());
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<KasProvider>();
    final invoices = provider.periodInvoices;
    final paidCount =
        invoices.where((e) => e.status == InvoiceStatus.paid).length;
    final unpaidCount = invoices.length - paidCount;
    final filtered = _filtered(invoices);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Tagihan Iuran',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Row(
                    children: [
                      Text(
                        '${AppFormatters.currency(FeeCalculator.monthlyFee)} / bln',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 6),
                      InkWell(
                        onTap: _generating ? null : _ensureInvoices,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: _generating
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(
                                  Icons.sync_rounded,
                                  size: 16,
                                  color: AppColors.textPrimary,
                                ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _TripleMetricBox(
                      label: 'Total Tagihan',
                      value: '${invoices.length}',
                      textColor: AppColors.textPrimary,
                      bgColor: AppColors.background,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _TripleMetricBox(
                      label: 'Sudah Bayar',
                      value: '$paidCount',
                      textColor: AppColors.success,
                      bgColor: AppColors.success.withValues(alpha: 0.1),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _TripleMetricBox(
                      label: 'Belum Bayar',
                      value: '$unpaidCount',
                      textColor: AppColors.warning,
                      bgColor: AppColors.warning.withValues(alpha: 0.12),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppSearchField(
          controller: _searchController,
          hintText: 'Cari anggota...',
          onChanged: (val) => setState(() => _query = val),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _Chip(
                label: 'Semua',
                selected: _filter == _InvoiceFilter.all,
                onTap: () => setState(() => _filter = _InvoiceFilter.all),
              ),
              const SizedBox(width: 8),
              _Chip(
                label: 'Belum Bayar',
                selected: _filter == _InvoiceFilter.unpaid,
                onTap: () => setState(() => _filter = _InvoiceFilter.unpaid),
              ),
              const SizedBox(width: 8),
              _Chip(
                label: 'Terlambat',
                selected: _filter == _InvoiceFilter.late,
                onTap: () => setState(() => _filter = _InvoiceFilter.late),
              ),
              const SizedBox(width: 8),
              _Chip(
                label: 'Lunas',
                selected: _filter == _InvoiceFilter.paid,
                onTap: () => setState(() => _filter = _InvoiceFilter.paid),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (invoices.isEmpty)
          EmptyStateView(
            icon: Icons.receipt_long_outlined,
            message: 'Tagihan untuk periode ini belum tersedia.',
            actionLabel: 'Buat/Perbarui Tagihan',
            onAction: _ensureInvoices,
          )
        else if (filtered.isEmpty)
          const EmptyStateView(
            icon: Icons.filter_alt_off_outlined,
            message: 'Tidak ada tagihan yang sesuai filter atau pencarian.',
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: filtered.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, idx) {
              final item = filtered[idx];
              return _StitchInvoiceCard(
                breakdown: item,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => InvoiceDetailScreen(
                        invoiceId: item.invoice.id!,
                      ),
                    ),
                  );
                },
              );
            },
          ),
      ],
    );
  }
}

class _StitchInvoiceCard extends StatelessWidget {
  final InvoiceBreakdown breakdown;
  final VoidCallback onTap;

  const _StitchInvoiceCard({required this.breakdown, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final shortPeriod =
        '${AppFormatters.shortMonthNames[breakdown.invoice.month - 1]} ${breakdown.invoice.year}';
    final String subtitle;
    final String dueLabel;
    if (breakdown.invoice.isPaid && breakdown.invoice.paidAt != null) {
      subtitle =
          '$shortPeriod • Dibayar ${AppFormatters.shortDate(breakdown.invoice.paidAt!)}';
      dueLabel = 'Total Dibayar';
    } else if (breakdown.monthsLate > 0) {
      subtitle = 'Periode $shortPeriod • Terlambat ${breakdown.monthsLate} bulan';
      dueLabel = breakdown.penaltyPercent >= FeeCalculator.maxPenaltyPercent
          ? 'Total Tagihan (Denda maks 50%)'
          : 'Total Tagihan (+${breakdown.penaltyPercent}% denda)';
    } else {
      subtitle = 'Periode $shortPeriod • Tepat waktu';
      dueLabel = 'Total Tagihan';
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: AppColors.mutedSurface,
                  child: Text(
                    AppFormatters.initials(breakdown.member.name),
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        breakdown.member.name,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                StatusBadge.fromInvoiceStatus(breakdown.status),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dueLabel,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppFormatters.currency(breakdown.totalDue),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                if (!breakdown.invoice.isPaid)
                  ElevatedButton(
                    onPressed: onTap,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 9,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                    ),
                    child: const Text(
                      'Catat Bayar',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TripleMetricBox extends StatelessWidget {
  final String label;
  final String value;
  final Color textColor;
  final Color bgColor;

  const _TripleMetricBox({
    required this.label,
    required this.value,
    required this.textColor,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: textColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: textColor.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.textPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
