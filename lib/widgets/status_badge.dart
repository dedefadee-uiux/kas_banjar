import 'package:material_ui/material_ui.dart';

import '../models/kas_summaries.dart';
import '../theme/app_theme.dart';

class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;
  final bool showDot;

  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.showDot = false,
  });

  factory StatusBadge.fromInvoiceStatus(
    InvoiceStatus status, {
    String? customLabel,
  }) {
    switch (status) {
      case InvoiceStatus.paid:
        return StatusBadge(
          label: customLabel ?? 'Lunas',
          color: AppColors.success,
        );
      case InvoiceStatus.late:
        return StatusBadge(
          label: customLabel ?? 'Terlambat',
          color: AppColors.warning,
        );
      case InvoiceStatus.unpaid:
        return StatusBadge(
          label: customLabel ?? 'Belum Bayar',
          color: AppColors.textSecondary,
        );
    }
  }

  factory StatusBadge.memberActive(bool isActive, {bool showDot = false}) {
    return isActive
        ? StatusBadge(
            label: 'Aktif',
            color: AppColors.success,
            showDot: showDot,
          )
        : const StatusBadge(
            label: 'Tidak Aktif',
            color: AppColors.textSecondary,
          );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
          ] else if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
