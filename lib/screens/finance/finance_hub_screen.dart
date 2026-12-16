import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/kas_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_controls.dart';
import '../../widgets/state_views.dart';
import 'arrears_tab_view.dart';
import 'invoices_tab_view.dart';
import 'transaction_form_screen.dart';
import 'transactions_tab_view.dart';

class FinanceHubScreen extends StatelessWidget {
  final int activeSubTab;
  final ValueChanged<int> onSubTabChanged;

  const FinanceHubScreen({
    super.key,
    required this.activeSubTab,
    required this.onSubTabChanged,
  });

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<KasProvider>();
    final dashboard = provider.dashboard;

    return Scaffold(
      body: SafeArea(
        child: provider.isLoading && dashboard == null
            ? const Padding(
                padding: EdgeInsets.all(AppSpacing.screen),
                child: LoadingListSkeleton(itemCount: 5),
              )
            : provider.errorMessage != null && dashboard == null
                ? ErrorStateView(
                    message: provider.errorMessage!,
                    onRetry: provider.refreshAll,
                  )
                : RefreshIndicator(
                    onRefresh: provider.refreshAll,
                    child: ListView(
                      padding: const EdgeInsets.all(AppSpacing.screen),
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Keuangan',
                                    style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimary,
                                      letterSpacing: -0.4,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Tagihan iuran, transaksi & tunggakan',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (activeSubTab == 0)
                              MonthYearPicker(
                                year: provider.selectedYear,
                                month: provider.selectedMonth,
                                onChanged: provider.setPeriod,
                              )
                            else if (activeSubTab == 1)
                              InkWell(
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const TransactionFormScreen(),
                                    ),
                                  );
                                },
                                borderRadius:
                                    BorderRadius.circular(AppRadius.pill),
                                child: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: const BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.add_rounded,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(
                              AppRadius.control,
                            ),
                          ),
                          child: Row(
                            children: [
                              _HubTab(
                                label: 'Tagihan Iuran',
                                selected: activeSubTab == 0,
                                onTap: () => onSubTabChanged(0),
                              ),
                              _HubTab(
                                label: 'Transaksi',
                                selected: activeSubTab == 1,
                                onTap: () => onSubTabChanged(1),
                              ),
                              _HubTab(
                                label: 'Tunggakan',
                                selected: activeSubTab == 2,
                                onTap: () => onSubTabChanged(2),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (activeSubTab == 0)
                          const InvoicesTabView()
                        else if (activeSubTab == 1)
                          const TransactionsTabView()
                        else
                          const ArrearsTabView(),
                      ],
                    ),
                  ),
      ),
    );
  }
}

class _HubTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _HubTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
