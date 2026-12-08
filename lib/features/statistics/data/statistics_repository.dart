import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../debt/data/debt_receivable_model.dart';
import '../../transaction/data/transaction_model.dart';

/// Data class holding monthly statistics metrics.
class StatisticsData {
  const StatisticsData({
    required this.year,
    required this.month,
    required this.totalIncome,
    required this.totalExpense,
    required this.topCategoryName,
    required this.topCategoryAmount,
    required this.categoryBreakdown,
  });

  final int year;
  final int month;
  final int totalIncome;
  final int totalExpense;
  final String? topCategoryName;
  final int topCategoryAmount;
  final List<MapEntry<String, int>> categoryBreakdown; // Sorted DESC
}

/// Repository contract for fetching and computing monthly statistics.
abstract class StatisticsRepository {
  StatisticsData getStatisticsForMonth(int year, int month);
}

class StatisticsRepositoryImpl implements StatisticsRepository {
  @override
  StatisticsData getStatisticsForMonth(int year, int month) {
    final transactionsBox = Hive.box<TransactionModel>(AppConstants.transactionsBox);
    final debtsBox = Hive.box<DebtReceivableModel>(AppConstants.debtReceivablesBox);

    final transactions = transactionsBox.values.where((t) {
      final d = DateTime.fromMillisecondsSinceEpoch(t.date);
      return d.year == year && d.month == month;
    }).toList();

    final debts = debtsBox.values.where((d) {
      final dTime = DateTime.fromMillisecondsSinceEpoch(d.date);
      return dTime.year == year && dTime.month == month;
    }).toList();

    // Base income/expense
    final incomeTxs = transactions.where((t) => t.type == 'INCOME');
    final expenseTxs = transactions.where((t) => t.type == 'EXPENSE');

    final totalIncome = incomeTxs.fold<int>(0, (sum, t) => sum + t.amount);
    final totalExpenseBase = expenseTxs.fold<int>(0, (sum, t) => sum + t.amount);

    // Categories
    final categoryMap = <String, int>{};
    for (final t in expenseTxs) {
      categoryMap[t.category] = (categoryMap[t.category] ?? 0) + t.amount;
    }

    // Include paid debts as "Utang" expense in breakdown
    final paidDebtsAmount = debts.where((d) => d.type == 'DEBT').fold(0, (s, d) => s + d.paidAmount);
    if (paidDebtsAmount > 0) {
      categoryMap['Utang'] = (categoryMap['Utang'] ?? 0) + paidDebtsAmount;
    }

    // Include new receivables out as "Piutang" expense in breakdown
    final newReceivablesAmount = debts.where((d) => d.type == 'RECEIVABLE').fold(0, (s, d) => s + d.amount);
    if (newReceivablesAmount > 0) {
      categoryMap['Piutang'] = (categoryMap['Piutang'] ?? 0) + newReceivablesAmount;
    }

    final totalExpense = totalExpenseBase + paidDebtsAmount + newReceivablesAmount;

    final sortedCategories = categoryMap.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final topCategory = sortedCategories.isNotEmpty ? sortedCategories.first : null;

    return StatisticsData(
      year: year,
      month: month,
      totalIncome: totalIncome,
      totalExpense: totalExpense,
      topCategoryName: topCategory?.key,
      topCategoryAmount: topCategory?.value ?? 0,
      categoryBreakdown: sortedCategories,
    );
  }
}

final statisticsRepositoryProvider = Provider<StatisticsRepository>((ref) {
  return StatisticsRepositoryImpl();
});
