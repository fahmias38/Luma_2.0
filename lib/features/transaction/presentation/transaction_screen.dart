import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import 'transaction_notifier.dart';
import 'widgets/transaction_form_sheet.dart';

/// Main screen displaying the list of transactions, summaries, and filter options.
class TransactionScreen extends ConsumerWidget {
  const TransactionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const primaryIndigo = Color(0xFF4338CA);
    const emeraldGreen = Color(0xFF10B981);
    const roseRed = Color(0xFFF43F5E);

    final transactionState = ref.watch(transactionNotifierProvider);
    final transactions = transactionState.filteredTransactions;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaksi'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.read(transactionNotifierProvider.notifier).loadTransactions();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Summary Card
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: LumaCard(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(
                      children: [
                        const Text(
                          'Pemasukan',
                          style: TextStyle(color: Colors.grey),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          LumaFormatters.formatIdr(transactionState.totalIncome),
                          style: const TextStyle(
                            color: emeraldGreen,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                    Container(height: 30, width: 1, color: Colors.grey.shade300),
                    Column(
                      children: [
                        const Text(
                          'Pengeluaran',
                          style: TextStyle(color: Colors.grey),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          LumaFormatters.formatIdr(
                            transactionState.totalExpense,
                          ),
                          style: const TextStyle(
                            color: roseRed,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Filter Chips
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Semua')),
                    selected: transactionState.filter == TransactionFilter.all,
                    onSelected: (_) {
                      ref
                          .read(transactionNotifierProvider.notifier)
                          .setFilter(TransactionFilter.all);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Pemasukan')),
                    selected:
                        transactionState.filter == TransactionFilter.income,
                    onSelected: (_) {
                      ref
                          .read(transactionNotifierProvider.notifier)
                          .setFilter(TransactionFilter.income);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Pengeluaran')),
                    selected:
                        transactionState.filter == TransactionFilter.expense,
                    onSelected: (_) {
                      ref
                          .read(transactionNotifierProvider.notifier)
                          .setFilter(TransactionFilter.expense);
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // Transaction List
          Expanded(
            child: transactionState.isLoading && transactions.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : transactions.isEmpty
                    ? const EmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: 'Belum ada transaksi',
                        description:
                            'Tekan tombol + di bawah untuk mencatat transaksi baru.',
                      )
                    : ListView.builder(
                        itemCount: transactions.length,
                        itemBuilder: (context, index) {
                          final item = transactions[index];
                          final isIncome = item.type == 'INCOME';
                          return TransactionItem(
                            icon: isIncome
                                ? Icons.arrow_downward
                                : Icons.arrow_upward,
                            title: item.note.isNotEmpty
                                ? item.note
                                : item.category,
                            date: LumaFormatters.formatDateShort(item.date),
                            category: item.category,
                            amount: item.amount,
                            isIncome: isIncome,
                            paymentMethod: item.wallet,
                            onTap: () {
                              showModalBottomSheet(
                                context: context,
                                isScrollControlled: true,
                                builder: (_) => TransactionFormSheet(
                                  transactionToEdit: item,
                                ),
                              );
                            },
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: primaryIndigo,
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            builder: (_) => const TransactionFormSheet(),
          );
        },
      ),
    );
  }
}
