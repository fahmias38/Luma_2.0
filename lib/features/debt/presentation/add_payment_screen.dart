import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import 'debt_notifier.dart';

/// Form screen for recording an installment payment against a debt or receivable.
class AddPaymentScreen extends ConsumerStatefulWidget {
  const AddPaymentScreen({super.key, required this.debtId});

  final String debtId;

  @override
  ConsumerState<AddPaymentScreen> createState() => _AddPaymentScreenState();
}

class _AddPaymentScreenState extends ConsumerState<AddPaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  int _paymentDateMillis = DateTime.now().millisecondsSinceEpoch;

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final current = DateTime.fromMillisecondsSinceEpoch(_paymentDateMillis);
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _paymentDateMillis = picked.millisecondsSinceEpoch;
      });
    }
  }

  Future<void> _submit(int remainingAmount) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final amount = int.tryParse(_amountController.text.trim()) ?? 0;
    if (amount > remainingAmount) return;

    final success = await ref
        .read(debtNotifierProvider.notifier)
        .addPayment(
          debtId: widget.debtId,
          amount: amount,
          paymentDate: _paymentDateMillis,
          note: _noteController.text.trim(),
        );

    if (success && mounted) {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(debtDetailProvider(widget.debtId));
    final debtState = ref.watch(debtNotifierProvider);
    final theme = Theme.of(context);
    final remainingAmount = detail?.remainingAmount ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Catat Pembayaran',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: detail == null
          ? const Center(
              child: EmptyState(
                icon: Icons.search_off_outlined,
                title: 'Data Tidak Ditemukan',
                description:
                    'Catatan utang/piutang ini tidak tersedia untuk pembayaran.',
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Remaining Obligation Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(
                          alpha: 0.08,
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Sisa Kewajiban',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  LumaFormatters.formatIdr(remainingAmount),
                                  style: theme.textTheme.headlineSmall
                                      ?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: theme.colorScheme.primary,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          if (remainingAmount > 0)
                            TextButton(
                              onPressed: () {
                                _amountController.text = remainingAmount
                                    .toString();
                              },
                              child: const Text('Lunasi Penuh'),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _amountController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        labelText: 'Nominal Pembayaran (Rp)',
                        hintText:
                            'Maksimal ${LumaFormatters.formatIdr(remainingAmount)}',
                      ),
                      validator: (value) {
                        final parsed = int.tryParse(value?.trim() ?? '') ?? 0;
                        if (parsed <= 0) {
                          return 'Nominal harus lebih dari 0.';
                        }
                        if (parsed > remainingAmount) {
                          return 'Nominal melebihi sisa kewajiban (${LumaFormatters.formatIdr(remainingAmount)}).';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    InkWell(
                      onTap: _pickDate,
                      borderRadius: BorderRadius.circular(12),
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'Tanggal Pembayaran',
                          suffixIcon: Icon(
                            Icons.calendar_today,
                            size: 20,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        child: Text(
                          LumaFormatters.formatDateFull(_paymentDateMillis),
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _noteController,
                      maxLines: 3,
                      minLines: 1,
                      decoration: const InputDecoration(
                        labelText: 'Catatan (Opsional)',
                        hintText: 'Contoh: Cicilan tahap 1 via transfer',
                      ),
                    ),
                    if (debtState.errorMessage != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.errorSoftBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          debtState.errorMessage!,
                          style: const TextStyle(
                            color: AppColors.errorRedDark,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    LumaButton(
                      text: 'Simpan Pembayaran',
                      isLoading: debtState.isSubmitting,
                      enabled: remainingAmount > 0,
                      onPressed: () => _submit(remainingAmount),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
    );
  }
}
