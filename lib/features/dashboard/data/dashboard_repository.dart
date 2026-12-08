import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../debt/data/debt_receivable_model.dart';
import '../../debt/data/debt_receivable_repository.dart';
import '../../split_bill/data/split_bill_repository.dart';
import '../../transaction/data/transaction_model.dart';
import '../../transaction/data/transaction_repository.dart';

/// Data class holding aggregated dashboard metrics.
class DashboardData {
  const DashboardData({
    required this.balance,
    required this.totalIncome,
    required this.totalExpense,
    required this.totalUnpaidDebt,
    required this.totalUnpaidReceivable,
    required this.unpaidDebtCount,
    required this.unpaidReceivableCount,
    required this.topExpenseCategories,
    required this.recentTransactions,
  });

  final int balance;
  final int totalIncome;
  final int totalExpense;
  final int totalUnpaidDebt;
  final int totalUnpaidReceivable;
  final int unpaidDebtCount;
  final int unpaidReceivableCount;
  final List<MapEntry<String, int>> topExpenseCategories;
  final List<TransactionModel> recentTransactions;
}

/// Repository contract for Dashboard data aggregation.
abstract class DashboardRepository {
  /// Stream of aggregated dashboard metrics based on period filter (all/month).
  Stream<DashboardData> watchDashboardData({bool currentMonthOnly = false});

  /// Trigger non-blocking remote sync for all modules.
  void syncAllRemotes();
}

class DashboardRepositoryImpl implements DashboardRepository {
  DashboardRepositoryImpl(this._ref);

  final Ref _ref;

  @override
  Stream<DashboardData> watchDashboardData({bool currentMonthOnly = false}) {
    final transactionsBox = Hive.box<TransactionModel>(AppConstants.transactionsBox);
    final debtsBox = Hive.box<DebtReceivableModel>(AppConstants.debtReceivablesBox);
    
    // Create a combined stream from both boxes
    final StreamController<DashboardData> controller = StreamController<DashboardData>.broadcast();

    void emitLatest() {
      if (controller.isClosed) return;
      
      var transactions = transactionsBox.values.toList();
      var debts = debtsBox.values.toList();
      
      final now = DateTime.now();

      if (currentMonthOnly) {
        transactions = transactions.where((t) {
          final d = DateTime.fromMillisecondsSinceEpoch(t.date);
          return d.year == now.year && d.month == now.month;
        }).toList();
        
        debts = debts.where((d) {
          final dt = DateTime.fromMillisecondsSinceEpoch(d.date);
          return dt.year == now.year && dt.month == now.month;
        }).toList();
      }

      // Calculate base income/expense
      final incomeTxs = transactions.where((t) => t.type == 'INCOME');
      final expenseTxs = transactions.where((t) => t.type == 'EXPENSE');
      
      final totalIncome = incomeTxs.fold<int>(0, (sum, t) => sum + t.amount);
      final totalExpense = expenseTxs.fold<int>(0, (sum, t) => sum + t.amount);

      // Receivables
      final receivables = debts.where((d) => d.type == 'RECEIVABLE');
      
      // Balance Formula from PRD:
      // Balance = (Total Income_all + Paid Receivables_all) - (Total Expense_all + Receivables Out_all)
      // Note: we calculate balance based on ALL time regardless of currentMonthOnly for Hero Card
      // Wait, hero balance is ALWAYS ALL TIME according to PRD:
      // "All-time net balance calculated as..."
      // Let's compute all-time balance separately!
      
      final allTransactions = transactionsBox.values.toList();
      final allDebts = debtsBox.values.toList();
      final allIncome = allTransactions.where((t) => t.type == 'INCOME').fold<int>(0, (s, t) => s + t.amount);
      final allExpense = allTransactions.where((t) => t.type == 'EXPENSE').fold<int>(0, (s, t) => s + t.amount);
      final allReceivables = allDebts.where((d) => d.type == 'RECEIVABLE').toList();
      final allPaidReceivables = allReceivables.fold<int>(0, (s, d) => s + d.paidAmount);
      final allReceivablesOut = allReceivables.fold<int>(0, (s, d) => s + d.amount);
      
      final balance = (allIncome + allPaidReceivables) - (allExpense + allReceivablesOut);

      // Unpaid Debt/Receivable metrics (based on period or all-time? Usually all-time or period, PRD doesn't specify, we'll use period filtered data as per PRD "filtered total...")
      final unpaidDebts = debts.where((d) => d.type == 'DEBT' && d.status != 'PAID');
      final totalUnpaidDebt = unpaidDebts.fold(0, (s, d) => s + (d.amount - d.paidAmount));
      
      final unpaidReceivables = receivables.where((d) => d.status != 'PAID');
      final totalUnpaidReceivable = unpaidReceivables.fold(0, (s, d) => s + (d.amount - d.paidAmount));

      // Top 3 Expense Categories
      // Combines filtered EXPENSE transactions with filtered paid debts ("Utang") and new receivables ("Piutang")
      final categoryMap = <String, int>{};
      for (final t in expenseTxs) {
        categoryMap[t.category] = (categoryMap[t.category] ?? 0) + t.amount;
      }
      
      // Paid debts for this period
      final paidDebtsAmount = debts.where((d) => d.type == 'DEBT').fold(0, (s, d) => s + d.paidAmount);
      if (paidDebtsAmount > 0) {
        categoryMap['Utang'] = (categoryMap['Utang'] ?? 0) + paidDebtsAmount;
      }
      
      // New receivables for this period (amount)
      final newReceivablesAmount = receivables.fold(0, (s, d) => s + d.amount);
      if (newReceivablesAmount > 0) {
        categoryMap['Piutang'] = (categoryMap['Piutang'] ?? 0) + newReceivablesAmount;
      }

      final sortedCategories = categoryMap.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final top3Categories = sortedCategories.take(3).toList();

      // Recent 4 transactions (from filtered)
      final recent = transactions.toList()..sort((a, b) => b.date.compareTo(a.date));
      final top4Recent = recent.take(4).toList();

      controller.add(DashboardData(
        balance: balance,
        totalIncome: totalIncome,
        totalExpense: totalExpense,
        totalUnpaidDebt: totalUnpaidDebt,
        totalUnpaidReceivable: totalUnpaidReceivable,
        unpaidDebtCount: unpaidDebts.length,
        unpaidReceivableCount: unpaidReceivables.length,
        topExpenseCategories: top3Categories,
        recentTransactions: top4Recent,
      ));
    }

    emitLatest();
    
    final txSub = transactionsBox.watch().listen((_) => emitLatest());
    final debtSub = debtsBox.watch().listen((_) => emitLatest());
    
    controller.onCancel = () {
      txSub.cancel();
      debtSub.cancel();
      controller.close();
    };

    return controller.stream;
  }

  @override
  void syncAllRemotes() {
    // Non-blocking sync
    Future.microtask(() async {
      try {
        await _ref.read(transactionRepositoryProvider).syncRemoteTransactions();
      } catch (_) {}
      try {
        await _ref.read(debtReceivableRepositoryProvider).syncRemoteDebts();
      } catch (_) {}
      try {
        await _ref.read(splitBillRepositoryProvider).syncRemoteSplitBills();
      } catch (_) {}
    });
  }
}

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepositoryImpl(ref);
});
