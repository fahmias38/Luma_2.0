import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../data/transaction_model.dart';
import 'transaction_notifier.dart';
import 'widgets/transaction_detail_sheet.dart';
import 'widgets/transaction_form_sheet.dart';

/// Main screen displaying the list of transactions, summaries, and filter options.
class TransactionScreen extends ConsumerStatefulWidget {
  const TransactionScreen({super.key});

  @override
  ConsumerState<TransactionScreen> createState() => _TransactionScreenState();
}

class _TransactionScreenState extends ConsumerState<TransactionScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(transactionNotifierProvider).searchQuery,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _pickDateFilter(DateTime? currentSelectedDate) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: currentSelectedDate ?? now,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      ref.read(transactionNotifierProvider.notifier).setSelectedDate(picked);
    }
  }

  Future<void> _openFormDialog({TransactionModel? transactionToEdit}) {
    return showDialog<void>(
      context: context,
      builder: (_) =>
          TransactionFormSheet(transactionToEdit: transactionToEdit),
    );
  }

  Future<void> _openDetailDialog(TransactionModel transaction) async {
    final shouldEdit = await showDialog<bool>(
      context: context,
      builder: (_) => TransactionDetailSheet(transaction: transaction),
    );
    if (shouldEdit == true && mounted) {
      await _openFormDialog(transactionToEdit: transaction);
    }
  }

  @override
  Widget build(BuildContext context) {
    const primaryIndigo = Color(0xFF4338CA);
    const emeraldGreen = Color(0xFF10B981);
    const roseRed = Color(0xFFF43F5E);

    final transactionState = ref.watch(transactionNotifierProvider);
    final transactions = transactionState.filteredTransactions;

    // Group transactions by formatted group date string
    final Map<String, List<TransactionModel>> groupedTransactions = {};
    for (final t in transactions) {
      final dateKey = LumaFormatters.formatGroupDate(t.date);
      groupedTransactions.putIfAbsent(dateKey, () => []).add(t);
    }

    final hasActiveFilters =
        transactionState.searchQuery.trim().isNotEmpty ||
        transactionState.selectedDate != null ||
        transactionState.filter != TransactionFilter.all;

    return Scaffold(
      backgroundColor: AppColors.canvasBackground,
      appBar: AppBar(
        title: const Text(
          'Riwayat Transaksi',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF1E293B),
            fontSize: 22,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      body: Column(
        children: [
          // Search Bar & Calendar Filter Button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: (val) {
                      ref
                          .read(transactionNotifierProvider.notifier)
                          .setSearchQuery(val);
                    },
                    decoration: InputDecoration(
                      hintText: 'Cari transaksi...',
                      prefixIcon: const Icon(Icons.search, color: Colors.grey),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: IconButton(
                    icon: const Icon(
                      Icons.calendar_today_outlined,
                      color: primaryIndigo,
                    ),
                    tooltip: 'Filter berdasarkan tanggal',
                    onPressed: () =>
                        _pickDateFilter(transactionState.selectedDate),
                  ),
                ),
              ],
            ),
          ),
          if (transactionState.selectedDate != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: InputChip(
                  avatar: const Icon(
                    Icons.event_rounded,
                    size: 16,
                    color: primaryIndigo,
                  ),
                  label: Text(
                    'Tanggal: ${LumaFormatters.formatDateFull(transactionState.selectedDate!.millisecondsSinceEpoch)}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: primaryIndigo,
                    ),
                  ),
                  backgroundColor: primaryIndigo.withValues(alpha: 0.08),
                  side: BorderSide(
                    color: primaryIndigo.withValues(alpha: 0.25),
                  ),
                  deleteIconColor: primaryIndigo,
                  onDeleted: () {
                    ref
                        .read(transactionNotifierProvider.notifier)
                        .setSelectedDate(null);
                  },
                ),
              ),
            ),
          // Filter Chips (Semua, Pemasukan, Pengeluaran)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              children: [
                _buildFilterChip(
                  context,
                  ref,
                  label: 'Semua',
                  filter: TransactionFilter.all,
                  current: transactionState.filter,
                  primaryIndigo: primaryIndigo,
                ),
                const SizedBox(width: 8),
                _buildFilterChip(
                  context,
                  ref,
                  label: 'Pemasukan',
                  filter: TransactionFilter.income,
                  current: transactionState.filter,
                  primaryIndigo: primaryIndigo,
                ),
                const SizedBox(width: 8),
                _buildFilterChip(
                  context,
                  ref,
                  label: 'Pengeluaran',
                  filter: TransactionFilter.expense,
                  current: transactionState.filter,
                  primaryIndigo: primaryIndigo,
                ),
              ],
            ),
          ),
          // Summary Cards wrapped in an outer white LumaCard container
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: LumaCard(
              child: Row(
                children: [
                  Expanded(
                    child: LumaCard(
                      backgroundColor: AppColors.inputBackground,
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Pengeluaran',
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    color: roseRed.withValues(alpha: 0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.arrow_upward,
                                    color: roseRed,
                                    size: 14,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                LumaFormatters.formatIdr(
                                  transactionState.summaryExpense,
                                ),
                                style: const TextStyle(
                                  color: roseRed,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: LumaCard(
                      backgroundColor: AppColors.inputBackground,
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Pemasukan',
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    color: emeraldGreen.withValues(alpha: 0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.arrow_downward,
                                    color: emeraldGreen,
                                    size: 14,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                LumaFormatters.formatIdr(
                                  transactionState.summaryIncome,
                                ),
                                style: const TextStyle(
                                  color: emeraldGreen,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Transaction List grouped by date
          Expanded(
            child: transactionState.isLoading && transactions.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : transactions.isEmpty
                    ? EmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: hasActiveFilters
                            ? 'Transaksi tidak ditemukan'
                            : 'Belum ada transaksi',
                        description: hasActiveFilters
                            ? 'Coba ubah kata kunci pencarian, filter tipe, atau tanggal.'
                            : 'Tekan tombol + di bawah untuk mencatat transaksi baru.',
                      )
                    : ListView.builder(
                        itemCount: groupedTransactions.keys.length,
                        itemBuilder: (context, groupIndex) {
                          final dateKey =
                              groupedTransactions.keys.elementAt(groupIndex);
                          final groupItems = groupedTransactions[dateKey]!;

                          // Calculate daily total for this date group
                          final dailyTotal = groupItems.fold<num>(
                            0,
                            (sum, t) =>
                                sum +
                                (t.type == 'INCOME' ? t.amount : -t.amount),
                          );

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16.0,
                                  vertical: 8.0,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      dateKey,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF64748B),
                                        fontSize: 13,
                                      ),
                                    ),
                                    Text(
                                      LumaFormatters.formatIdr(
                                        dailyTotal,
                                        isIncome: dailyTotal >= 0,
                                      ),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.grey,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              ...groupItems.map((item) {
                                final isIncome = item.type == 'INCOME';
                                return Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16.0,
                                    vertical: 4.0,
                                  ),
                                  child: LumaCard(
                                    child: TransactionItem(
                                      icon: isIncome
                                          ? Icons.arrow_downward
                                          : Icons.arrow_upward,
                                      title: item.note.isNotEmpty
                                          ? item.note
                                          : item.category,
                                      category: item.category,
                                      amount: item.amount,
                                      isIncome: isIncome,
                                      onTap: () => _openDetailDialog(item),
                                    ),
                                  ),
                                );
                              }),
                              const SizedBox(height: 12),
                            ],
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: primaryIndigo,
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () => _openFormDialog(),
      ),
    );
  }

  Widget _buildFilterChip(
    BuildContext context,
    WidgetRef ref, {
    required String label,
    required TransactionFilter filter,
    required TransactionFilter current,
    required Color primaryIndigo,
  }) {
    final isSelected = current == filter;
    return Expanded(
      child: InkWell(
        onTap: () {
          ref.read(transactionNotifierProvider.notifier).setFilter(filter);
        },
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? primaryIndigo : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected ? primaryIndigo : Colors.grey.shade300,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : const Color(0xFF64748B),
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}
