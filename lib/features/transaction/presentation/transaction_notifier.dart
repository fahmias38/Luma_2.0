import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../data/transaction_model.dart';
import '../data/transaction_repository.dart';

enum TransactionFilter { all, income, expense }

class TransactionState {
  const TransactionState({
    this.transactions = const [],
    this.filter = TransactionFilter.all,
    this.searchQuery = '',
    this.selectedDate,
    this.isLoading = false,
    this.errorMessage,
  });

  final List<TransactionModel> transactions;
  final TransactionFilter filter;
  final String searchQuery;
  final DateTime? selectedDate;
  final bool isLoading;
  final String? errorMessage;

  List<TransactionModel> get dateFilteredTransactions {
    if (selectedDate == null) {
      return transactions;
    }
    return transactions.where((t) {
      final dt = DateTime.fromMillisecondsSinceEpoch(t.date);
      return dt.year == selectedDate!.year &&
          dt.month == selectedDate!.month &&
          dt.day == selectedDate!.day;
    }).toList();
  }

  List<TransactionModel> get filteredTransactions {
    var list = dateFilteredTransactions;
    switch (filter) {
      case TransactionFilter.all:
        break;
      case TransactionFilter.income:
        list = list.where((t) => t.type == 'INCOME').toList();
        break;
      case TransactionFilter.expense:
        list = list.where((t) => t.type == 'EXPENSE').toList();
        break;
    }

    final query = searchQuery.trim().toLowerCase();
    if (query.isNotEmpty) {
      list = list.where((t) {
        return t.category.toLowerCase().contains(query) ||
            t.note.toLowerCase().contains(query) ||
            t.wallet.toLowerCase().contains(query);
      }).toList();
    }

    return list;
  }

  int get totalIncome {
    return transactions
        .where((t) => t.type == 'INCOME')
        .fold(0, (sum, t) => sum + t.amount);
  }

  int get totalExpense {
    return transactions
        .where((t) => t.type == 'EXPENSE')
        .fold(0, (sum, t) => sum + t.amount);
  }

  int get summaryIncome {
    return dateFilteredTransactions
        .where((t) => t.type == 'INCOME')
        .fold(0, (sum, t) => sum + t.amount);
  }

  int get summaryExpense {
    return dateFilteredTransactions
        .where((t) => t.type == 'EXPENSE')
        .fold(0, (sum, t) => sum + t.amount);
  }

  int get netBalance => totalIncome - totalExpense;

  TransactionState copyWith({
    List<TransactionModel>? transactions,
    TransactionFilter? filter,
    String? searchQuery,
    DateTime? selectedDate,
    bool clearSelectedDate = false,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return TransactionState(
      transactions: transactions ?? this.transactions,
      filter: filter ?? this.filter,
      searchQuery: searchQuery ?? this.searchQuery,
      selectedDate:
          clearSelectedDate ? null : (selectedDate ?? this.selectedDate),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class TransactionNotifier extends Notifier<TransactionState> {
  TransactionRepository get _repository =>
      ref.read(transactionRepositoryProvider);

  @override
  TransactionState build() {
    final localItems = _repository.getTransactions();
    Future.microtask(() => loadTransactions());
    return TransactionState(transactions: localItems);
  }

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

  void setFilter(TransactionFilter filter) {
    state = state.copyWith(filter: filter);
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setSelectedDate(DateTime? date) {
    if (date == null) {
      state = state.copyWith(clearSelectedDate: true);
    } else {
      state = state.copyWith(selectedDate: date);
    }
  }

  Future<void> addTransaction({
    required String type,
    required int amount,
    required String category,
    required String wallet,
    required String note,
    required int date,
  }) async {
    final newTransaction = TransactionModel(
      id: const Uuid().v4(),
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

  Future<void> updateTransaction(TransactionModel transaction) async {
    await _repository.updateTransaction(transaction);
    state = state.copyWith(transactions: _repository.getTransactions());
  }

  Future<void> deleteTransaction(String id) async {
    await _repository.deleteTransaction(id);
    state = state.copyWith(transactions: _repository.getTransactions());
  }
}

final transactionNotifierProvider =
    NotifierProvider<TransactionNotifier, TransactionState>(
  TransactionNotifier.new,
);
