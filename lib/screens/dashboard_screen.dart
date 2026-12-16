import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/cash_transaction.dart';
import '../providers/kas_provider.dart';
import '../services/formatters.dart';
import '../theme/app_theme.dart';
import '../widgets/app_cards.dart';
import '../widgets/list_tiles.dart';
import '../widgets/state_views.dart';
import 'finance/invoice_detail_screen.dart';
import 'finance/transaction_form_screen.dart';
import 'members/member_form_screen.dart';
import 'settings/initial_balance_screen.dart';

class DashboardScreen extends StatelessWidget {
  final void Function(int tabIndex, {int? financeSubTab}) onNavigateTab;

  const DashboardScreen({super.key, required this.onNavigateTab});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<KasProvider>();
    final dashboard = provider.dashboard;
    final now = DateTime.now();
    final currentShortPeriod =
        '${AppFormatters.shortMonthNames[now.month - 1]} ${now.year}';

    return Scaffold(
      body: SafeArea(
        child: provider.isLoading && dashboard == null
            ? const DashboardSkeleton()
            : provider.errorMessage != null && dashboard == null
                ? ErrorStateView(
                    message: 'Data dashboard gagal dimuat',
                    onRetry: provider.refreshAll,
                  )
                : dashboard == null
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
                                        'Selamat datang di Kas Banjar',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        'Halo, Bendahara',
                                        style: TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textPrimary,
                                          letterSpacing: -0.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Stack(
                                  children: [
                                    InkWell(
                                      onTap: () =>
                                          onNavigateTab(2, financeSubTab: 2),
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.pill,
                                      ),
                                      child: Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: AppColors.surface,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: AppColors.border,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.notifications_none_rounded,
                                          size: 20,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                    if (dashboard
                                        .unpaidInvoicesPreview.isNotEmpty)
                                      Positioned(
                                        right: 9,
                                        top: 9,
                                        child: Container(
                                          width: 8,
                                          height: 8,
                                          decoration: const BoxDecoration(
                                            color: AppColors.danger,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(width: 8),
                                InkWell(
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            const InitialBalanceScreen(),
                                      ),
                                    );
                                  },
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.pill),
                                  child: const CircleAvatar(
                                    radius: 20,
                                    backgroundColor: AppColors.primary,
                                    child: Text(
                                      'BD',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (!dashboard.isInitialBalanceConfigured) ...[
                              const SizedBox(height: 14),
                              _InitialBalancePromptCard(
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const InitialBalanceScreen(),
                                    ),
                                  );
                                },
                              ),
                            ],
                            const SizedBox(height: 16),
                            BalanceCard(
                              totalBalance: dashboard.totalBalance,
                              monthIncome: dashboard.currentMonthIncome,
                              monthExpense: dashboard.currentMonthExpense,
                              periodBadge: currentShortPeriod,
                              onTapPeriodOrSettings: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const InitialBalanceScreen(),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 14),
                            PaymentProgressCard(
                              paidCount: dashboard.paidInvoicesThisMonth,
                              totalCount: dashboard.totalInvoicesThisMonth,
                            ),
                            const SizedBox(height: AppSpacing.section),
                            const Text(
                              'Aksi Cepat',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: _QuickActionItem(
                                    icon: Icons.person_add_alt_1_outlined,
                                    label: 'Tambah\nAnggota',
                                    onTap: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              const MemberFormScreen(),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _QuickActionItem(
                                    icon: Icons.payments_outlined,
                                    label: 'Catat\nBayar',
                                    highlighted: true,
                                    onTap: () =>
                                        onNavigateTab(2, financeSubTab: 0),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _QuickActionItem(
                                    icon: Icons.receipt_long_outlined,
                                    label: 'Catat\nKeluar',
                                    onTap: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              const TransactionFormScreen(
                                            initialType:
                                                TransactionType.expense,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _QuickActionItem(
                                    icon: Icons.warning_amber_rounded,
                                    label: 'Lihat\nTunggakan',
                                    onTap: () =>
                                        onNavigateTab(2, financeSubTab: 2),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.section),
                            _SectionHeader(
                              title: 'Tagihan Belum Dibayar',
                              onSeeAll: () =>
                                  onNavigateTab(2, financeSubTab: 0),
                            ),
                            const SizedBox(height: 10),
                            if (dashboard.unpaidInvoicesPreview.isEmpty)
                              const EmptyStateView(
                                icon: Icons.check_circle_outline_rounded,
                                iconColor: AppColors.success,
                                message: 'Semua tagihan saat ini sudah lunas.',
                              )
                            else
                              ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount:
                                    dashboard.unpaidInvoicesPreview.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (_, idx) {
                                  final item =
                                      dashboard.unpaidInvoicesPreview[idx];
                                  return InvoiceListTile(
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
                            const SizedBox(height: AppSpacing.section),
                            _SectionHeader(
                              title: 'Transaksi Terbaru',
                              onSeeAll: () =>
                                  onNavigateTab(2, financeSubTab: 1),
                            ),
                            const SizedBox(height: 10),
                            if (dashboard.recentTransactions.isEmpty)
                              const EmptyStateView(
                                icon: Icons.swap_horiz_rounded,
                                message:
                                    'Belum ada transaksi. Catat transaksi pertama Anda.',
                              )
                            else
                              ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: dashboard.recentTransactions.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (_, idx) {
                                  final tx = dashboard.recentTransactions[idx];
                                  return TransactionListTile(
                                    transaction: tx,
                                    onTap: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => TransactionFormScreen(
                                            transaction: tx,
                                          ),
                                        ),
                                      );
                                    },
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

class _InitialBalancePromptCard extends StatelessWidget {
  final VoidCallback onTap;

  const _InitialBalancePromptCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.account_balance_wallet_outlined,
              color: AppColors.warning,
              size: 19,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Saldo awal belum diatur',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Atur saldo awal agar laporan kas akurat.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: onTap,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
            child: const Text(
              'Atur',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool highlighted;
  final VoidCallback onTap;

  const _QuickActionItem({
    required this.icon,
    required this.label,
    this.highlighted = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 6),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: highlighted ? AppColors.primary : AppColors.mutedSurface,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 19,
                color: highlighted ? Colors.white : AppColors.primary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
                height: 1.25,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback onSeeAll;

  const _SectionHeader({required this.title, required this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        TextButton(
          onPressed: onSeeAll,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.textSecondary,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text(
            'Lihat Semua',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
