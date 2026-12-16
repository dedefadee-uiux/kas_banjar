import 'package:material_ui/material_ui.dart';

import '../models/cash_transaction.dart';
import '../models/kas_summaries.dart';
import '../models/member.dart';
import '../services/formatters.dart';
import '../theme/app_theme.dart';
import 'status_badge.dart';

class MemberListTile extends StatelessWidget {
  final Member member;
  final String? statusSubtitle;
  final bool highlightAvatar;
  final VoidCallback onTap;

  const MemberListTile({
    super.key,
    required this.member,
    this.statusSubtitle,
    this.highlightAvatar = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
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
              radius: 21,
              backgroundColor: highlightAvatar && member.isActive
                  ? AppColors.primary
                  : AppColors.mutedSurface,
              child: Text(
                AppFormatters.initials(member.name),
                style: TextStyle(
                  color: highlightAvatar && member.isActive
                      ? Colors.white
                      : AppColors.textPrimary,
                  fontSize: 13,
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
                    member.name,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    member.phone,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  if (statusSubtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      statusSubtitle!,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            StatusBadge.memberActive(member.isActive),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
              size: 19,
            ),
          ],
        ),
      ),
    );
  }
}

class InvoiceListTile extends StatelessWidget {
  final InvoiceBreakdown breakdown;
  final bool showAvatar;
  final VoidCallback onTap;

  const InvoiceListTile({
    super.key,
    required this.breakdown,
    this.showAvatar = true,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final shortPeriod =
        '${AppFormatters.shortMonthNames[breakdown.invoice.month - 1]} ${breakdown.invoice.year}';
    final String subtitle;
    if (breakdown.invoice.isPaid && breakdown.invoice.paidAt != null) {
      subtitle =
          'Dibayar ${AppFormatters.shortDate(breakdown.invoice.paidAt!)}';
    } else if (breakdown.monthsLate > 0) {
      subtitle = '$shortPeriod • Terlambat ${breakdown.monthsLate} bln';
    } else {
      subtitle = '$shortPeriod • Tepat waktu';
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Row(
          children: [
            if (showAvatar) ...[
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
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    breakdown.member.name,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  AppFormatters.currency(breakdown.totalDue),
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                StatusBadge.fromInvoiceStatus(breakdown.status),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class TransactionListTile extends StatelessWidget {
  final CashTransaction transaction;
  final VoidCallback? onTap;

  const TransactionListTile({
    super.key,
    required this.transaction,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isIncome = transaction.type == TransactionType.income;
    final accentColor = isIncome ? AppColors.success : AppColors.danger;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isIncome
                    ? Icons.arrow_downward_rounded
                    : Icons.arrow_upward_rounded,
                size: 18,
                color: accentColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    transaction.description,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${transaction.category} • ${AppFormatters.shortDate(transaction.date)}',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11.5,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              AppFormatters.signedCurrency(
                transaction.amount,
                isIncome: isIncome,
              ),
              style: TextStyle(
                color: accentColor,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
