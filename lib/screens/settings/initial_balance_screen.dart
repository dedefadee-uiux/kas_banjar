import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../providers/kas_provider.dart';
import '../../services/formatters.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_controls.dart';

class InitialBalanceScreen extends StatefulWidget {
  const InitialBalanceScreen({super.key});

  @override
  State<InitialBalanceScreen> createState() => _InitialBalanceScreenState();
}

class _InitialBalanceScreenState extends State<InitialBalanceScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late DateTime _effectiveDate;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final setting = context.read<KasProvider>().cashSetting;
    _amountController = TextEditingController(
      text: setting != null ? setting.initialBalance.toString() : '',
    );
    final now = DateTime.now();
    _effectiveDate =
        setting?.effectiveDate ?? DateTime(now.year, now.month, 1);
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _effectiveDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _effectiveDate = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final provider = context.read<KasProvider>();
    final alreadyConfigured = provider.cashSetting != null;
    if (alreadyConfigured) {
      final confirmed = await ConfirmActionDialog.show(
        context,
        title: 'Ubah Saldo Awal?',
        description:
            'Saldo awal digunakan sebagai dasar perhitungan seluruh saldo kas dan laporan bulanan. Mengubah saldo awal akan memperbarui seluruh perhitungan saldo.',
        confirmLabel: 'Ubah Saldo Awal',
      );
      if (!confirmed || !mounted) return;
    }

    setState(() => _isSaving = true);
    try {
      final amount = int.parse(_amountController.text.trim());
      await provider.saveInitialBalance(
        initialBalance: amount,
        effectiveDate: _effectiveDate,
      );
      if (!mounted) return;
      AppSnackbars.showSuccess(context, 'Saldo awal berhasil disimpan');
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      AppSnackbars.showError(context, 'Gagal menyimpan saldo awal: $e');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final existing = context.watch<KasProvider>().cashSetting;

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: const Text('Atur Saldo Awal'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.screen),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.account_balance_wallet_outlined,
                            size: 20,
                            color: AppColors.primary,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Dasar Perhitungan Kas',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Saldo awal adalah jumlah uang kas yang sudah tersedia sebelum pencatatan di aplikasi dimulai. Rumus saldo akhir adalah Saldo Awal + Pemasukan − Pengeluaran.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                          height: 1.45,
                        ),
                      ),
                      if (existing != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.mutedSurface,
                            borderRadius: BorderRadius.circular(AppRadius.control),
                          ),
                          child: Text(
                            'Saldo awal tersimpan saat ini: ${AppFormatters.currency(existing.initialBalance)}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.section),
                const Text(
                  'Nominal Saldo Awal (Rp)',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    hintText: 'Contoh: 1500000',
                    prefixText: 'Rp ',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Nominal saldo awal wajib diisi (isi 0 jika belum ada)';
                    }
                    final parsed = int.tryParse(value.trim());
                    if (parsed == null || parsed < 0) {
                      return 'Nominal harus bernilai nol atau lebih';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                const Text(
                  'Tanggal Berlaku',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 15,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.control),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 18,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          AppFormatters.fullDate(_effectiveDate),
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                AppPrimaryButton(
                  label: 'Simpan Saldo Awal',
                  onPressed: _save,
                  isLoading: _isSaving,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
