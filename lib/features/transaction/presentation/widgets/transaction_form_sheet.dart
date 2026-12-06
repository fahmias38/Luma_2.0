import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/transaction_model.dart';
import '../transaction_notifier.dart';

/// Modal bottom sheet for adding or editing a transaction.
class TransactionFormSheet extends ConsumerStatefulWidget {
  const TransactionFormSheet({super.key, this.transactionToEdit});

  final TransactionModel? transactionToEdit;

  @override
  ConsumerState<TransactionFormSheet> createState() =>
      _TransactionFormSheetState();
}

class _TransactionFormSheetState extends ConsumerState<TransactionFormSheet> {
  late String _type;
  late TextEditingController _amountController;
  late TextEditingController _noteController;
  late String _category;
  late String _wallet;
  late int _dateEpoch;

  @override
  void initState() {
    super.initState();
    final edit = widget.transactionToEdit;
    _type = edit?.type ?? 'EXPENSE';
    _amountController = TextEditingController(
      text: edit != null ? edit.amount.toString() : '',
    );
    _noteController = TextEditingController(text: edit?.note ?? '');

    final defaultCategories = _type == 'INCOME'
        ? TransactionCategories.incomeCategories
        : TransactionCategories.expenseCategories;

    _category = edit?.category ?? defaultCategories.first;
    _wallet = edit?.wallet ?? TransactionWallets.walletOptions.first;
    _dateEpoch = edit?.date ?? DateTime.now().millisecondsSinceEpoch;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const emeraldGreen = Color(0xFF10B981);
    const roseRed = Color(0xFFF43F5E);

    final categories = _type == 'INCOME'
        ? TransactionCategories.incomeCategories
        : TransactionCategories.expenseCategories;

    if (!categories.contains(_category)) {
      _category = categories.first;
    }

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 16,
        right: 16,
        top: 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  widget.transactionToEdit == null
                      ? 'Tambah Transaksi'
                      : 'Edit Transaksi',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Type Selector
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Pemasukan')),
                    selected: _type == 'INCOME',
                    selectedColor: emeraldGreen.withValues(alpha: 0.2),
                    labelStyle: TextStyle(
                      color: _type == 'INCOME' ? emeraldGreen : Colors.grey,
                      fontWeight: FontWeight.bold,
                    ),
                    onSelected: (selected) {
                      if (selected) {
                        setState(() {
                          _type = 'INCOME';
                          _category =
                              TransactionCategories.incomeCategories.first;
                        });
                      }
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Pengeluaran')),
                    selected: _type == 'EXPENSE',
                    selectedColor: roseRed.withValues(alpha: 0.2),
                    labelStyle: TextStyle(
                      color: _type == 'EXPENSE' ? roseRed : Colors.grey,
                      fontWeight: FontWeight.bold,
                    ),
                    onSelected: (selected) {
                      if (selected) {
                        setState(() {
                          _type = 'EXPENSE';
                          _category =
                              TransactionCategories.expenseCategories.first;
                        });
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Nominal (Rp)',
                prefixText: 'Rp ',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Kategori',
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _category,
                  isExpanded: true,
                  items: categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _category = val);
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),
            InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Dompet / Metode Pembayaran',
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _wallet,
                  isExpanded: true,
                  items: TransactionWallets.walletOptions
                      .map((w) => DropdownMenuItem(value: w, child: Text(w)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _wallet = val);
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _noteController,
              decoration: const InputDecoration(
                labelText: 'Catatan (Opsional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: DateTime.fromMillisecondsSinceEpoch(_dateEpoch),
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                );
                if (picked != null) {
                  setState(() => _dateEpoch = picked.millisecondsSinceEpoch);
                }
              },
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Tanggal',
                  border: OutlineInputBorder(),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(LumaFormatters.formatDateFull(_dateEpoch)),
                    const Icon(Icons.calendar_today, size: 20),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            LumaButton(
              text: widget.transactionToEdit == null ? 'Simpan' : 'Perbarui',
              onPressed: () async {
                final amountText = _amountController.text.trim();
                final amount = int.tryParse(amountText) ?? 0;
                if (amount <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Nominal harus lebih besar dari 0'),
                    ),
                  );
                  return;
                }

                final notifier = ref.read(transactionNotifierProvider.notifier);
                if (widget.transactionToEdit == null) {
                  await notifier.addTransaction(
                    type: _type,
                    amount: amount,
                    category: _category,
                    wallet: _wallet,
                    note: _noteController.text.trim(),
                    date: _dateEpoch,
                  );
                } else {
                  final updated = widget.transactionToEdit!.copyWith(
                    type: _type,
                    amount: amount,
                    category: _category,
                    wallet: _wallet,
                    note: _noteController.text.trim(),
                    date: _dateEpoch,
                  );
                  await notifier.updateTransaction(updated);
                }

                if (context.mounted) {
                  Navigator.pop(context);
                }
              },
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
