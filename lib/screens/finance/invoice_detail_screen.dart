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

class InvoiceDetailScreen extends StatefulWidget {
  final int invoiceId;

  const InvoiceDetailScreen({super.key, required this.invoiceId});

  @override
  State<InvoiceDetailScreen> createState() => _InvoiceDetailScreenState();
}

class _InvoiceDetailScreenState extends State<InvoiceDetailScreen> {
  InvoiceBreakdown? _breakdown;
  bool _loading = true;
  String? _error;

  DateTime _paymentDate = DateTime.now();
  final _noteController = TextEditingController();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await context
          .read<KasProvider>()
          .getInvoiceBreakdown(widget.invoiceId);
      if (mounted) {
        setState(() {
          _breakdown = data;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Gagal memuat detail tagihan: $e';
          _loading = false;
        });
      }
    }
  }

  Future<void> _pickPaymentDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _paymentDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _paymentDate = picked);
    }
  }

  Future<void> _confirmAndPay(InvoiceBreakdown raw) async {
    final preview = FeeCalculator.breakdown(
      invoice: raw.invoice,
      member: raw.member,
      asOf: _paymentDate,
    );
    final period = AppFormatters.monthYear(
      preview.invoice.year,
      preview.invoice.month,
    );

    final confirmed = await ConfirmActionDialog.show(
      context,
      title: 'Konfirmasi Pembayaran',
      description:
          'Catat pembayaran tagihan $period atas nama ${preview.member.name} sebesar ${AppFormatters.currency(preview.totalDue)}?',
      confirmLabel: 'Konfirmasi & Simpan',
    );
    if (!confirmed || !mounted) return;

    setState(() => _isSaving = true);
    try {
      await context.read<KasProvider>().payInvoice(
            invoiceId: raw.invoice.id!,
            paymentDate: _paymentDate,
            note: _noteController.text,
          );
      if (!mounted) return;
      AppSnackbars.showSuccess(context, 'Pembayaran berhasil dicatat');
      await _load();
    } catch (e) {
      if (!mounted) return;
      AppSnackbars.showError(
        context,
        'Pembayaran belum tersimpan. Silakan coba lagi.',
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: const Text('Detail Tagihan'),
      ),
      body: _loading
          ? const Padding(
              padding: EdgeInsets.all(AppSpacing.screen),
              child: LoadingListSkeleton(itemCount: 3),
            )
          : _error != null
              ? ErrorStateView(message: _error!, onRetry: _load)
              : _breakdown == null
                  ? const Center(child: Text('Tagihan tidak ditemukan'))
                  : _buildContent(_breakdown!),
    );
  }

  Widget _buildContent(InvoiceBreakdown stored) {
    final b = stored.invoice.isPaid
        ? stored
        : FeeCalculator.breakdown(
            invoice: stored.invoice,
            member: stored.member,
            asOf: _paymentDate,
          );
    final period = AppFormatters.monthYear(b.invoice.year, b.invoice.month);
    final formattedDate =
        '${_paymentDate.day.toString().padLeft(2, '0')}/${_paymentDate.month.toString().padLeft(2, '0')}/${_paymentDate.year}';

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.screen),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.primary,
                  child: Text(
                    AppFormatters.initials(b.member.name),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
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
                        b.member.name,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Tagihan $period',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                StatusBadge.fromInvoiceStatus(b.status),
              ],
            ),
          ),
          const SizedBox(height: 14),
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
                  b.invoice.isPaid
                      ? 'Total Yang Telah Dibayar'
                      : 'Total Yang Harus Dibayar',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFB5B5BE),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  AppFormatters.currency(b.totalDue),
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -0.7,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  b.monthsLate > 0
                      ? 'Termasuk denda keterlambatan ${b.monthsLate} bulan (${b.penaltyPercent}%)'
                      : 'Tanpa denda keterlambatan',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF9C9CA4),
                  ),
                ),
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
                  'Rincian Perhitungan',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 14),
                _DetailLine(
                  label: 'Iuran pokok bulanan',
                  value: AppFormatters.currency(b.invoice.amount),
                ),
                const SizedBox(height: 10),
                _DetailLine(
                  label: 'Keterlambatan',
                  value: '${b.monthsLate} bulan',
                  valueColor: b.monthsLate > 0
                      ? AppColors.warning
                      : AppColors.textPrimary,
                ),
                const SizedBox(height: 10),
                _DetailLine(
                  label:
                      'Persentase denda (5% × ${b.monthsLate} bln)',
                  value: '${b.penaltyPercent}%',
                ),
                const SizedBox(height: 10),
                _DetailLine(
                  label: 'Nominal denda',
                  value: b.penaltyAmount > 0
                      ? '+${AppFormatters.currency(b.penaltyAmount)}'
                      : AppFormatters.currency(0),
                  valueColor: b.penaltyAmount > 0
                      ? AppColors.danger
                      : AppColors.textPrimary,
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Divider(),
                ),
                _DetailLine(
                  label: 'Total Pembayaran',
                  value: AppFormatters.currency(b.totalDue),
                  isBold: true,
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(AppRadius.control),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Aturan Kas Banjar: Denda 5% per bulan keterlambatan, batas maksimal 50% (Rp10.000) untuk keterlambatan 10 bulan atau lebih.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (b.invoice.isPaid && b.invoice.paidAt != null)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(
                  color: AppColors.success.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.success,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Pembayaran Telah Dicatat',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.success,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Tanggal bayar: ${AppFormatters.fullDate(b.invoice.paidAt!)}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Konfirmasi Pembayaran',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Tunai ke Bendahara',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Tanggal Pembayaran',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: _isSaving ? null : _pickPaymentDate,
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 13,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(AppRadius.control),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            formattedDate,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const Icon(
                            Icons.calendar_today_outlined,
                            size: 16,
                            color: AppColors.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _noteController,
                    enabled: !_isSaving,
                    decoration: const InputDecoration(
                      hintText: 'Catatan opsional (mis. Tunai rapat banjar)',
                      fillColor: AppColors.background,
                    ),
                  ),
                  const SizedBox(height: 16),
                  AppPrimaryButton(
                    icon: Icons.check_circle_outline_rounded,
                    label:
                        'Catat Pembayaran • ${AppFormatters.currency(b.totalDue)}',
                    onPressed: () => _confirmAndPay(stored),
                    isLoading: _isSaving,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;
  final Color? valueColor;

  const _DetailLine({
    required this.label,
    required this.value,
    this.isBold = false,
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
            fontSize: isBold ? 15 : 13,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w400,
            color: isBold ? AppColors.textPrimary : AppColors.textSecondary,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isBold ? 17 : 13.5,
            fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
            color: valueColor ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
