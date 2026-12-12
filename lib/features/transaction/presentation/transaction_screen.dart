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
class TransactionScreen extends ConsumerWidget {
  const TransactionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const primaryIndigo = Color(0xFF4338CA);
    const emeraldGreen = Color(0xFF10B981);
    const roseRed = Color(0xFFF43F5E);

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final searchBg = isDark ? AppColors.surfaceDark : Colors.white;

    final transactionState = ref.watch(transactionNotifierProvider);
    final transactions = transactionState.filteredTransactions;

    // Group transactions by formatted group date string
    final Map<String, List<TransactionModel>> groupedTransactions = {};
    for (final t in transactions) {
      final dateKey = LumaFormatters.formatGroupDate(t.date);
      groupedTransactions.putIfAbsent(dateKey, () => []).add(t);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Riwayat Transaksi',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : Color(0xFF1E293B),
            fontSize: 22,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      body: Column(
        children: [
          // Search Bar & Filter Button
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 8.0,
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: (val) {
                      ref
                          .read(transactionNotifierProvider.notifier)
                          .setSearchQuery(val);
                    },
                    decoration: InputDecoration(
                      hintText: 'Cari transaksi...',
                      prefixIcon: const Icon(Icons.search, color: Colors.grey),
                      filled: true,
                      fillColor: searchBg,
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
                    color: searchBg,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: IconButton(
                    icon: const Icon(
                      Icons.calendar_today_outlined,
                      color: primaryIndigo,
                    ),
                    tooltip: 'Filter berdasarkan tanggal',
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now(),
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null && context.mounted) {
                        final dateStr = LumaFormatters.formatDateFull(
                          picked.millisecondsSinceEpoch,
                        );
                        ref
                            .read(transactionNotifierProvider.notifier)
                            .setSearchQuery(dateStr);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Memfilter transaksi tanggal: $dateStr',
                            ),
                            action: SnackBarAction(
                              label: 'Reset',
                              onPressed: () {
                                ref
                                    .read(transactionNotifierProvider.notifier)
                                    .setSearchQuery('');
                              },
                            ),
                          ),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
          // Filter Chips (Semua, Pemasukan, Pengeluaran)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 8.0,
            ),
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
          // Summary Cards with dark theme adaptation
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: LumaCard(
              backgroundColor: isDark ? AppColors.neutralDark : Colors.white,
              child: Row(
                children: [
                  Expanded(
                    child: LumaCard(
                      backgroundColor: isDark
                          ? AppColors.surfaceDark
                          : AppColors.inputBackground,
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Pengeluaran',
                                  style: TextStyle(
                                    color: isDark
                                        ? theme.colorScheme.onSurfaceVariant
                                        : Colors.grey,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? roseRed.withValues(alpha: 0.2)
                                        : roseRed.withValues(alpha: 0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.arrow_upward,
                                    color: isDark ? roseRed : roseRed,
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
                                  transactionState.totalExpense,
                                ),
                                style: TextStyle(
                                  color: isDark ? roseRed : roseRed,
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
                      backgroundColor: isDark
                          ? AppColors.surfaceDark
                          : AppColors.inputBackground,
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Pemasukan',
                                  style: TextStyle(
                                    color: isDark
                                        ? theme.colorScheme.onSurfaceVariant
                                        : Colors.grey,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? emeraldGreen.withValues(alpha: 0.2)
                                        : emeraldGreen.withValues(alpha: 0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.arrow_downward,
                                    color: isDark ? emeraldGreen : emeraldGreen,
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
                                  transactionState.totalIncome,
                                ),
                                style: TextStyle(
                                  color: isDark ? emeraldGreen : emeraldGreen,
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
                ? const EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'Belum ada transaksi',
                    description:
                        'Tekan tombol + di bawah untuk mencatat transaksi baru.',
                  )
                : ListView.builder(
                    itemCount: groupedTransactions.keys.length,
                    itemBuilder: (context, groupIndex) {
                      final dateKey = groupedTransactions.keys.elementAt(
                        groupIndex,
                      );
                      final groupItems = groupedTransactions[dateKey]!;

                      // Calculate daily total for this date group
                      final dailyTotal = groupItems.fold<num>(
                        0,
                        (sum, t) =>
                            sum + (t.type == 'INCOME' ? t.amount : -t.amount),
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
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                                backgroundColor: isDark
                                    ? AppColors.surfaceDark
                                    : Colors.white,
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
                                  onTap: () {
                                    showDialog(
                                      context: context,
                                      builder: (_) => TransactionDetailSheet(
                                        transaction: item,
                                      ),
                                    );
                                  },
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
        onPressed: () {
          showDialog(
            context: context,
            builder: (_) => const TransactionFormSheet(),
          );
        },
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isSelected = current == filter;
    final idleBg = isDark ? AppColors.surfaceDark : Colors.white;
    final idleBorder = isDark
        ? theme.colorScheme.outline
        : Colors.grey.shade300;
    final idleText = isDark
        ? theme.colorScheme.onSurfaceVariant
        : const Color(0xFF64748B);

    return Expanded(
      child: InkWell(
        onTap: () {
          ref.read(transactionNotifierProvider.notifier).setFilter(filter);
        },
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? primaryIndigo : idleBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected ? primaryIndigo : idleBorder,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : idleText,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}
