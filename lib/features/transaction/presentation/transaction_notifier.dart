import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/transaction_model.dart';
import '../data/transaction_repository.dart';

/// Transaction filter options for the transaction list.
enum TransactionFilter { all, income, expense }

/// Immutable state holding transactions, current filter, and loading status.
class TransactionState {
  const TransactionState({
    this.transactions = const [],
    this.filter = TransactionFilter.all,
    this.isLoading = false,
    this.errorMessage,
  });

  final List<TransactionModel> transactions;
  final TransactionFilter filter;
  final bool isLoading;
  final String? errorMessage;

  /// Returns transactions filtered by [filter].
  List<TransactionModel> get filteredTransactions {
    switch (filter) {
      case TransactionFilter.all:
        return transactions;
      case TransactionFilter.income:
        return transactions.where((t) => t.type == 'INCOME').toList();
      case TransactionFilter.expense:
        return transactions.where((t) => t.type == 'EXPENSE').toList();
    }
  }

  /// Total income across all loaded transactions.
  int get totalIncome {
    return transactions
        .where((t) => t.type == 'INCOME')
        .fold(0, (sum, t) => sum + t.amount);
  }

  /// Total expense across all loaded transactions.
  int get totalExpense {
    return transactions
        .where((t) => t.type == 'EXPENSE')
        .fold(0, (sum, t) => sum + t.amount);
  }

  /// Net balance (income - expense).
  int get netBalance => totalIncome - totalExpense;

  TransactionState copyWith({
    List<TransactionModel>? transactions,
    TransactionFilter? filter,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return TransactionState(
      transactions: transactions ?? this.transactions,
      filter: filter ?? this.filter,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Riverpod Notifier managing transaction state and operations.
class TransactionNotifier extends Notifier<TransactionState> {
  TransactionRepository get _repository =>
      ref.read(transactionRepositoryProvider);

  @override
  TransactionState build() {
    final localItems = _repository.getTransactions();
    Future.microtask(() => loadTransactions());
    return TransactionState(transactions: localItems);
  }

  /// Syncs with Supabase and reloads local transactions.
  Future<void> loadTransactions() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _repository.syncRemoteTransactions();
      final items = _repository.getTransactions();
      state = state.copyWith(transactions: items, isLoading: false);
    } catch (e) {
      final items = _repository.getTransactions();
      state = state.copyWith(
        transactions: items,
        isLoading: false,
        errorMessage: e.toString(),
      );
    }
  }

  /// Sets the active transaction filter.
  void setFilter(TransactionFilter filter) {
    state = state.copyWith(filter: filter);
  }

  /// Adds a new transaction.
  Future<void> addTransaction({
    required String type,
    required int amount,
    required String category,
    required String wallet,
    required String note,
    required int date,
  }) async {
    final newTransaction = TransactionModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: '',
      type: type,
      amount: amount,
      category: category,
      wallet: wallet,
      note: note,
      date: date,
    );

    await _repository.addTransaction(newTransaction);
    state = state.copyWith(transactions: _repository.getTransactions());
  }

  /// Updates an existing transaction.
  Future<void> updateTransaction(TransactionModel transaction) async {
    await _repository.updateTransaction(transaction);
    state = state.copyWith(transactions: _repository.getTransactions());
  }

  /// Deletes a transaction by id.
  Future<void> deleteTransaction(String id) async {
    await _repository.deleteTransaction(id);
    state = state.copyWith(transactions: _repository.getTransactions());
  }
}

/// Global Riverpod provider for [TransactionNotifier].
final transactionNotifierProvider =
    NotifierProvider<TransactionNotifier, TransactionState>(
  TransactionNotifier.new,
);
