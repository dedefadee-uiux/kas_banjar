import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/kas_summaries.dart';
import '../../providers/kas_provider.dart';
import '../../services/formatters.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_controls.dart';
import '../../widgets/state_views.dart';
import '../../widgets/status_badge.dart';
import 'member_arrears_detail_screen.dart';

class ArrearsTabView extends StatefulWidget {
  const ArrearsTabView({super.key});

  @override
  State<ArrearsTabView> createState() => _ArrearsTabViewState();
}

class _ArrearsTabViewState extends State<ArrearsTabView> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final arrears = context.watch<KasProvider>().arrears;
    final totalArrears =
        arrears.fold<int>(0, (sum, item) => sum + item.totalArrears);
    final filtered = arrears.where((item) {
      if (_query.trim().isEmpty) return true;
      return item.member.name
          .toLowerCase()
          .contains(_query.trim().toLowerCase());
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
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
                  const Text(
                    'Total Keseluruhan Tunggakan',
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFFB5B5BE),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(
                      '${arrears.length} Anggota',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                AppFormatters.currency(totalArrears),
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -0.7,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Termasuk akumulasi denda keterlambatan',
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFF8E8E96),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (arrears.isNotEmpty) ...[
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Tunggakan Anggota',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                'Terbesar di atas',
                style: TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AppSearchField(
            controller: _searchController,
            hintText: 'Cari nama anggota',
            onChanged: (val) => setState(() => _query = val),
          ),
          const SizedBox(height: 12),
        ],
        if (arrears.isEmpty)
          const EmptyStateView(
            icon: Icons.check_circle_outline_rounded,
            iconColor: AppColors.success,
            title: 'Tidak ada tunggakan',
            message: 'Semua tagihan iuran anggota periode ini sudah lunas.',
          )
        else if (filtered.isEmpty)
          const EmptyStateView(
            icon: Icons.person_search_outlined,
            message: 'Anggota menunggak tidak ditemukan.',
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: filtered.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, idx) {
              final item = filtered[idx];
              return _ArrearsItemTile(
                summary: item,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => MemberArrearsDetailScreen(
                        memberId: item.member.id!,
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

class _ArrearsItemTile extends StatelessWidget {
  final MemberArrearsSummary summary;
  final VoidCallback onTap;

  const _ArrearsItemTile({required this.summary, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final maxLate = summary.unpaidInvoices.fold<int>(
      0,
      (prev, item) => item.monthsLate > prev ? item.monthsLate : prev,
    );
    final isSevere = maxLate >= 10;
    final badgeStatus =
        summary.hasLate ? InvoiceStatus.late : InvoiceStatus.unpaid;

    final String badgeLabel;
    if (isSevere) {
      badgeLabel = 'Terlambat Berat';
    } else if (maxLate > 0) {
      badgeLabel = 'Terlambat $maxLate bln';
    } else {
      badgeLabel = 'Belum Bayar';
    }

    final avatarBg = isSevere
        ? AppColors.danger.withValues(alpha: 0.12)
        : summary.hasLate
            ? AppColors.warning.withValues(alpha: 0.14)
            : AppColors.mutedSurface;
    final avatarFg = isSevere
        ? AppColors.danger
        : summary.hasLate
            ? AppColors.warning
            : AppColors.textPrimary;

    final subtitle = isSevere
        ? '${summary.unpaidCount} bulan belum bayar • Denda maks 50%'
        : summary.hasLate
            ? '${summary.unpaidCount} bulan belum bayar • Termasuk denda'
            : '${summary.unpaidCount} bulan belum bayar • Tanpa denda';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: avatarBg,
              child: Text(
                AppFormatters.initials(summary.member.name),
                style: TextStyle(
                  color: avatarFg,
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
                    summary.member.name,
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
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  StatusBadge(
                    label: badgeLabel,
                    color: isSevere
                        ? AppColors.danger
                        : (badgeStatus == InvoiceStatus.late
                            ? AppColors.warning
                            : AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  AppFormatters.currency(summary.totalArrears),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: isSevere ? AppColors.danger : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
