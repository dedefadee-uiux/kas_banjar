import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/kas_summaries.dart';
import '../../models/member.dart';
import '../../providers/kas_provider.dart';
import '../../services/formatters.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_controls.dart';
import '../../widgets/state_views.dart';
import '../../widgets/status_badge.dart';
import '../finance/invoice_detail_screen.dart';
import '../finance/member_arrears_detail_screen.dart';
import 'member_form_screen.dart';

class MemberDetailScreen extends StatefulWidget {
  final int memberId;

  const MemberDetailScreen({super.key, required this.memberId});

  @override
  State<MemberDetailScreen> createState() => _MemberDetailScreenState();
}

class _MemberDetailScreenState extends State<MemberDetailScreen> {
  List<InvoiceBreakdown>? _invoices;
  bool _loadingInvoices = true;
  String? _invoiceError;

  @override
  void initState() {
    super.initState();
    _loadInvoices();
  }

  Future<void> _loadInvoices() async {
    setState(() {
      _loadingInvoices = true;
      _invoiceError = null;
    });
    try {
      final list =
          await context.read<KasProvider>().getMemberInvoices(widget.memberId);
      if (mounted) {
        setState(() {
          _invoices = list;
          _loadingInvoices = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _invoiceError = 'Gagal memuat riwayat tagihan: $e';
          _loadingInvoices = false;
        });
      }
    }
  }

  Future<void> _handleDelete(Member member) async {
    final provider = context.read<KasProvider>();
    final hasInvoices = await provider.hasMemberInvoices(member.id!);
    if (!mounted) return;

    if (hasInvoices) {
      if (!member.isActive) {
        AppSnackbars.showError(
          context,
          'Anggota sudah berstatus Tidak Aktif dan memiliki riwayat keuangan yang harus dipertahankan.',
        );
        return;
      }
      final confirmDeactivate = await ConfirmActionDialog.show(
        context,
        title: 'Nonaktifkan Anggota?',
        description:
            '${member.name} memiliki riwayat tagihan/pembayaran sehingga tidak dihapus permanen agar catatan kas tetap akurat. Nonaktifkan anggota ini?',
        confirmLabel: 'Nonaktifkan',
        isDestructive: true,
      );
      if (!confirmDeactivate || !mounted) return;
      await provider.deactivateMember(member.id!);
      if (!mounted) return;
      AppSnackbars.showSuccess(context, 'Anggota berhasil dinonaktifkan');
      return;
    }

    final confirmed = await ConfirmActionDialog.show(
      context,
      title: 'Hapus data anggota?',
      description:
          'Tindakan ini akan menghapus data anggota (${member.name}) dari daftar aktif. Pastikan tidak ada transaksi yang terputus.',
      confirmLabel: 'Hapus',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    try {
      await provider.deleteMember(member.id!);
      if (!mounted) return;
      AppSnackbars.showSuccess(context, 'Anggota berhasil dihapus');
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      AppSnackbars.showError(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<KasProvider>();
    final member = provider.members
        .where((m) => m.id == widget.memberId)
        .cast<Member?>()
        .firstOrNull;

    if (member == null) {
      return Scaffold(
        appBar: AppBar(
          leading: const AppBackButton(),
          title: const Text('Detail Anggota'),
        ),
        body: const Center(child: Text('Data anggota tidak ditemukan')),
      );
    }

    final invoices = _invoices ?? const <InvoiceBreakdown>[];
    final unpaid = invoices.where((e) => !e.invoice.isPaid).toList();
    final totalArrears =
        unpaid.fold<int>(0, (sum, item) => sum + item.totalDue);

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: const Text('Detail Anggota'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await provider.refreshAll();
          await _loadInvoices();
        },
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screen),
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: member.isActive
                        ? AppColors.primary
                        : AppColors.mutedSurface,
                    child: Text(
                      AppFormatters.initials(member.name),
                      style: TextStyle(
                        color: member.isActive
                            ? Colors.white
                            : AppColors.textSecondary,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    member.name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    member.address,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  StatusBadge.memberActive(member.isActive, showDot: true),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Informasi Kontak',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _InfoRow(
                    icon: Icons.location_on_outlined,
                    label: 'Alamat',
                    value: member.address,
                  ),
                  const SizedBox(height: 10),
                  _InfoRow(
                    icon: Icons.phone_outlined,
                    label: 'Nomor HP',
                    value: member.phone,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Total Tunggakan',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFFB5B5BE),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppFormatters.currency(totalArrears),
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          unpaid.isEmpty
                              ? 'Semua tagihan sudah lunas'
                              : '${unpaid.length} tagihan belum lunas (termasuk denda)',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF8E8E96),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (unpaid.isNotEmpty)
                    ElevatedButton(
                      onPressed: () async {
                        if (unpaid.length == 1) {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => InvoiceDetailScreen(
                                invoiceId: unpaid.first.invoice.id!,
                              ),
                            ),
                          );
                        } else {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => MemberArrearsDetailScreen(
                                memberId: member.id!,
                              ),
                            ),
                          );
                        }
                        await _loadInvoices();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.primary,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                      ),
                      child: const Text(
                        'Bayar',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.section),
            const Text(
              'Riwayat Pembayaran Iuran',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            if (_loadingInvoices)
              const LoadingListSkeleton(itemCount: 3)
            else if (_invoiceError != null)
              ErrorStateView(
                message: _invoiceError!,
                onRetry: _loadInvoices,
              )
            else if (invoices.isEmpty)
              const EmptyStateView(
                icon: Icons.receipt_long_outlined,
                message: 'Belum ada riwayat tagihan untuk anggota ini.',
              )
            else
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: invoices.length,
                  separatorBuilder: (_, _) => const Divider(indent: 16, endIndent: 16),
                  itemBuilder: (_, idx) {
                    final item = invoices[idx];
                    return _MemberInvoiceRow(
                      item: item,
                      onTap: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => InvoiceDetailScreen(
                              invoiceId: item.invoice.id!,
                            ),
                          ),
                        );
                        await _loadInvoices();
                      },
                    );
                  },
                ),
              ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => MemberFormScreen(member: member),
                        ),
                      );
                      await _loadInvoices();
                    },
                    icon: const Icon(Icons.edit_outlined, size: 17),
                    label: const Text('Edit Anggota'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.control),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextButton.icon(
                    onPressed: () => _handleDelete(member),
                    icon: const Icon(Icons.delete_outline, size: 17),
                    label: const Text('Hapus Anggota'),
                    style: TextButton.styleFrom(
                      backgroundColor: AppColors.danger.withValues(alpha: 0.1),
                      foregroundColor: AppColors.danger,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.control),
                      ),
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

class _MemberInvoiceRow extends StatelessWidget {
  final InvoiceBreakdown item;
  final VoidCallback onTap;

  const _MemberInvoiceRow({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final period = AppFormatters.monthYear(
      item.invoice.year,
      item.invoice.month,
    );
    final String subtitle;
    if (item.invoice.isPaid && item.invoice.paidAt != null) {
      subtitle =
          'Dibayar ${AppFormatters.shortDate(item.invoice.paidAt!)} • ${AppFormatters.currency(item.totalDue)}';
    } else if (item.penaltyAmount > 0) {
      subtitle =
          'Pokok ${AppFormatters.currency(item.invoice.amount)} • Denda ${item.penaltyPercent}% (${AppFormatters.currency(item.penaltyAmount)})';
    } else {
      subtitle =
          'Pokok ${AppFormatters.currency(item.invoice.amount)} • Denda Rp0';
    }

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    period,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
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
            const SizedBox(width: 8),
            StatusBadge.fromInvoiceStatus(item.status),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.textSecondary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
