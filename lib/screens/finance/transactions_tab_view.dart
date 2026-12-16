import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/cash_transaction.dart';
import '../../providers/kas_provider.dart';
import '../../services/formatters.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_cards.dart';
import '../../widgets/app_controls.dart';
import '../../widgets/list_tiles.dart';
import '../../widgets/state_views.dart';
import 'transaction_form_screen.dart';

enum _TxFilter { all, income, expense }

class TransactionsTabView extends StatefulWidget {
  const TransactionsTabView({super.key});

  @override
  State<TransactionsTabView> createState() => _TransactionsTabViewState();
}

class _TransactionsTabViewState extends State<TransactionsTabView> {
  _TxFilter _filter = _TxFilter.all;

  List<CashTransaction> _applyFilter(List<CashTransaction> all) {
    return all.where((tx) {
      switch (_filter) {
        case _TxFilter.all:
          return true;
        case _TxFilter.income:
          return tx.type == TransactionType.income;
        case _TxFilter.expense:
          return tx.type == TransactionType.expense;
      }
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<KasProvider>();
    final allTx = provider.transactions;
    final filtered = _applyFilter(allTx);
    final periodLabel = AppFormatters.monthYear(
      provider.selectedYear,
      provider.selectedMonth,
    );

    final periodIncome = allTx
        .where((e) => e.type == TransactionType.income)
        .fold<int>(0, (sum, e) => sum + e.amount);
    final periodExpense = allTx
        .where((e) => e.type == TransactionType.expense)
        .fold<int>(0, (sum, e) => sum + e.amount);

    final grouped = <String, List<CashTransaction>>{};
    for (final tx in filtered) {
      final dateKey = AppFormatters.fullDate(tx.date);
      grouped.putIfAbsent(dateKey, () => []).add(tx);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: MonthYearPicker(
            year: provider.selectedYear,
            month: provider.selectedMonth,
            onChanged: provider.setPeriod,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: SummaryMetricCard(
                label: 'Pemasukan',
                value: AppFormatters.signedCurrency(
                  periodIncome,
                  isIncome: true,
                ),
                subtitle: periodLabel,
                icon: Icons.arrow_downward_rounded,
                accentColor: AppColors.success,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SummaryMetricCard(
                label: 'Pengeluaran',
                value: AppFormatters.signedCurrency(
                  periodExpense,
                  isIncome: false,
                ),
                subtitle: periodLabel,
                icon: Icons.arrow_upward_rounded,
                accentColor: AppColors.danger,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: Row(
            children: [
              _SegmentButton(
                label: 'Semua',
                selected: _filter == _TxFilter.all,
                onTap: () => setState(() => _filter = _TxFilter.all),
              ),
              _SegmentButton(
                label: 'Pemasukan',
                selected: _filter == _TxFilter.income,
                onTap: () => setState(() => _filter = _TxFilter.income),
              ),
              _SegmentButton(
                label: 'Pengeluaran',
                selected: _filter == _TxFilter.expense,
                onTap: () => setState(() => _filter = _TxFilter.expense),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (filtered.isEmpty)
          EmptyStateView(
            icon: Icons.swap_horiz_rounded,
            message: 'Belum ada transaksi pada periode ini.',
            actionLabel: 'Tambah Transaksi',
            onAction: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const TransactionFormScreen(),
                ),
              );
            },
          )
        else
          ...grouped.entries.map((entry) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.key,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: entry.value.length,
                      separatorBuilder: (_, _) =>
                          const Divider(indent: 16, endIndent: 16),
                      itemBuilder: (_, idx) {
                        final tx = entry.value[idx];
                        return TransactionListTile(
                          transaction: tx,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    TransactionFormScreen(transaction: tx),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }
}

class _SegmentButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.mutedSurface : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
