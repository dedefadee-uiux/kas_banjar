import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/cash_transaction.dart';
import '../../models/kas_summaries.dart';
import '../../providers/kas_provider.dart';
import '../../services/formatters.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_controls.dart';

class TransactionFormScreen extends StatefulWidget {
  final CashTransaction? transaction;
  final TransactionType initialType;

  const TransactionFormScreen({
    super.key,
    this.transaction,
    this.initialType = TransactionType.expense,
  });

  bool get isEditing => transaction != null;

  @override
  State<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends State<TransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late TransactionType _type;
  late final TextEditingController _amountController;
  late final TextEditingController _descriptionController;
  late DateTime _date;
  late String _category;
  bool _isSaving = false;

  // Opsi hubungkan ke tagihan iuran (UI-11 saat Pemasukan + Iuran anggota)
  int? _selectedLinkedInvoiceId;

  bool get _isLinkedInvoice => widget.transaction?.isLinkedToInvoice ?? false;

  @override
  void initState() {
    super.initState();
    final tx = widget.transaction;
    _type = tx?.type ?? widget.initialType;
    _amountController = TextEditingController(
      text: tx != null ? tx.amount.toString() : '',
    );
    _descriptionController = TextEditingController(
      text: tx?.description ?? '',
    );
    _date = tx?.date ?? DateTime.now();

    final availableCategories = CashTransaction.categoriesFor(_type);
    if (tx != null && availableCategories.contains(tx.category)) {
      _category = tx.category;
    } else {
      _category = tx?.category ?? availableCategories.first;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _onTypeChanged(TransactionType next) {
    if (_isLinkedInvoice || _type == next) return;
    setState(() {
      _type = next;
      _category = CashTransaction.categoriesFor(next).first;
      _selectedLinkedInvoiceId = null;
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    final provider = context.read<KasProvider>();

    try {
      // Jika transaksi pemasukan dihubungkan ke tagihan iuran yang belum lunas,
      // jalankan alur payInvoice agar status tagihan dan transaksi tetap konsisten.
      if (!widget.isEditing &&
          _type == TransactionType.income &&
          _category == 'Iuran anggota' &&
          _selectedLinkedInvoiceId != null) {
        await provider.payInvoice(
          invoiceId: _selectedLinkedInvoiceId!,
          paymentDate: _date,
          note: _descriptionController.text.trim(),
        );
        if (!mounted) return;
        AppSnackbars.showSuccess(context, 'Pembayaran berhasil dicatat');
        Navigator.of(context).pop(true);
        return;
      }

      final amount = int.parse(_amountController.text.trim());
      final tx = CashTransaction(
        id: widget.transaction?.id,
        type: _type,
        amount: amount,
        date: _date,
        category: _category,
        description: _descriptionController.text.trim(),
        invoiceId: widget.transaction?.invoiceId,
      );

      if (widget.isEditing) {
        await provider.updateTransaction(tx);
      } else {
        await provider.addTransaction(tx);
      }

      if (!mounted) return;
      final successText = !widget.isEditing && _type == TransactionType.expense
          ? 'Pengeluaran berhasil dicatat'
          : 'Transaksi berhasil disimpan';
      AppSnackbars.showSuccess(context, successText);
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      AppSnackbars.showError(context, 'Gagal menyimpan transaksi: $e');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _delete() async {
    final tx = widget.transaction;
    if (tx?.id == null) return;

    final warning = _isLinkedInvoice
        ? 'Transaksi ini terhubung dengan pembayaran tagihan iuran. Menghapus transaksi akan mengembalikan status tagihan menjadi belum lunas dan memperbarui saldo kas.'
        : 'Transaksi "${tx!.description}" akan dihapus dan saldo kas akan dihitung ulang.';

    final confirmed = await ConfirmActionDialog.show(
      context,
      title: 'Hapus transaksi?',
      description: warning,
      confirmLabel: 'Hapus',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _isSaving = true);
    try {
      await context.read<KasProvider>().deleteTransaction(tx!.id!);
      if (!mounted) return;
      AppSnackbars.showSuccess(context, 'Transaksi berhasil dihapus');
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      AppSnackbars.showError(context, 'Gagal menghapus transaksi: $e');
      setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<KasProvider>();
    final categories = List<String>.from(CashTransaction.categoriesFor(_type));
    if (!categories.contains(_category)) {
      categories.add(_category);
    }

    final unpaidInvoices = provider.arrears
        .expand((a) => a.unpaidInvoices)
        .toList();

    final formattedDate =
        '${_date.day.toString().padLeft(2, '0')}/${_date.month.toString().padLeft(2, '0')}/${_date.year}';

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.isEditing ? 'Edit Transaksi' : 'Catat Transaksi'),
            const Text(
              'Pemasukan atau pengeluaran kas',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.screen),
                child: Form(
                  key: _formKey,
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_isLinkedInvoice) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.warning.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(
                                AppRadius.control,
                              ),
                            ),
                            child: const Text(
                              'Transaksi ini berasal dari pencatatan pembayaran iuran. Jenis dan nominal mengikuti tagihan terkait agar saldo tetap konsisten.',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textPrimary,
                                height: 1.4,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],
                        const _Label('Jenis Transaksi'),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: _TypeTile(
                                icon: Icons.arrow_downward_rounded,
                                label: 'Pemasukan',
                                selected: _type == TransactionType.income,
                                enabled: !_isLinkedInvoice,
                                onTap: () =>
                                    _onTypeChanged(TransactionType.income),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _TypeTile(
                                icon: Icons.arrow_upward_rounded,
                                label: 'Pengeluaran',
                                selected: _type == TransactionType.expense,
                                enabled: !_isLinkedInvoice,
                                onTap: () =>
                                    _onTypeChanged(TransactionType.expense),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const _Label('Nominal (Rupiah)'),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _amountController,
                          enabled: !_isLinkedInvoice &&
                              _selectedLinkedInvoiceId == null,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: const InputDecoration(
                            hintText: 'Contoh: 150000',
                            prefixText: 'Rp ',
                            fillColor: AppColors.background,
                          ),
                          validator: (value) {
                            if (_selectedLinkedInvoiceId != null) return null;
                            if (value == null || value.trim().isEmpty) {
                              return 'Nominal wajib diisi';
                            }
                            final parsed = int.tryParse(value.trim());
                            if (parsed == null || parsed <= 0) {
                              return 'Nominal harus lebih dari nol';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        const _Label('Tanggal Transaksi'),
                        const SizedBox(height: 8),
                        InkWell(
                          onTap: _pickDate,
                          borderRadius: BorderRadius.circular(
                            AppRadius.control,
                          ),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(
                                AppRadius.control,
                              ),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  formattedDate,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const Icon(
                                  Icons.calendar_today_outlined,
                                  size: 17,
                                  color: AppColors.textSecondary,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const _Label('Kategori'),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          initialValue: _category,
                          decoration: const InputDecoration(
                            fillColor: AppColors.background,
                          ),
                          items: categories
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(c),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() {
                                _category = val;
                                if (val != 'Iuran anggota') {
                                  _selectedLinkedInvoiceId = null;
                                }
                              });
                            }
                          },
                          validator: (val) => val == null || val.trim().isEmpty
                              ? 'Kategori wajib dipilih'
                              : null,
                        ),
                        if (!widget.isEditing &&
                            _type == TransactionType.income &&
                            _category == 'Iuran anggota' &&
                            unpaidInvoices.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(
                                AppRadius.control,
                              ),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Hubungkan ke Tagihan Iuran (Opsional)',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                DropdownButtonFormField<int?>(
                                  initialValue: _selectedLinkedInvoiceId,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    fillColor: AppColors.surface,
                                  ),
                                  items: [
                                    const DropdownMenuItem<int?>(
                                      value: null,
                                      child: Text(
                                        'Tidak dihubungkan (pemasukan manual)',
                                      ),
                                    ),
                                    ...unpaidInvoices.map((InvoiceBreakdown b) {
                                      final period = AppFormatters.monthYear(
                                        b.invoice.year,
                                        b.invoice.month,
                                      );
                                      return DropdownMenuItem<int?>(
                                        value: b.invoice.id,
                                        child: Text(
                                          '${b.member.name} • $period (${AppFormatters.currency(b.totalDue)})',
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      );
                                    }),
                                  ],
                                  onChanged: (invId) {
                                    setState(() {
                                      _selectedLinkedInvoiceId = invId;
                                      if (invId != null) {
                                        final chosen = unpaidInvoices
                                            .firstWhere((e) => e.invoice.id == invId);
                                        _amountController.text =
                                            chosen.totalDue.toString();
                                        if (_descriptionController.text
                                            .trim()
                                            .isEmpty) {
                                          _descriptionController.text =
                                              'Pembayaran iuran ${AppFormatters.monthYear(chosen.invoice.year, chosen.invoice.month)}';
                                        }
                                      }
                                    });
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        const _Label('Keterangan'),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _descriptionController,
                          textCapitalization: TextCapitalization.sentences,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            hintText:
                                'Contoh: Beli perlengkapan upacara piodalan',
                            fillColor: AppColors.background,
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Keterangan wajib diisi';
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                8,
                AppSpacing.screen,
                AppSpacing.screen,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppPrimaryButton(
                    label: widget.isEditing
                        ? 'Simpan Perubahan'
                        : 'Simpan Transaksi',
                    onPressed: _save,
                    isLoading: _isSaving,
                  ),
                  if (widget.isEditing) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: TextButton.icon(
                        onPressed: _isSaving ? null : _delete,
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: const Text(
                          'Hapus Transaksi',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        style: TextButton.styleFrom(
                          backgroundColor:
                              AppColors.danger.withValues(alpha: 0.1),
                          foregroundColor: AppColors.danger,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              AppRadius.control,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _TypeTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  const _TypeTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(AppRadius.control),
      child: Opacity(
        opacity: enabled ? 1.0 : 0.65,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : AppColors.background,
            borderRadius: BorderRadius.circular(AppRadius.control),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? Colors.white : AppColors.textPrimary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.white : AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
