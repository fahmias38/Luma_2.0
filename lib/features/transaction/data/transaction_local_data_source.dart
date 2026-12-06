import 'package:hive_flutter/hive_flutter.dart';
import '../../../../core/constants/app_constants.dart';
import 'transaction_model.dart';

/// Local data source for transactions using Hive.
class TransactionLocalDataSource {
  TransactionLocalDataSource();

  Box<TransactionModel> get _box =>
      Hive.box<TransactionModel>(AppConstants.transactionsBox);

  /// Ensures the transactions box is open.
  static Future<void> init() async {
    if (!Hive.isBoxOpen(AppConstants.transactionsBox)) {
      await Hive.openBox<TransactionModel>(AppConstants.transactionsBox);
    }
  }

  /// Returns all stored transactions sorted descending by date.
  List<TransactionModel> getAllTransactions() {
    return _box.values.toList()..sort((a, b) => b.date.compareTo(a.date));
  }

  /// Watches for changes in the transactions box.
  Stream<BoxEvent> watchTransactions() {
    return _box.watch();
  }

  /// Saves a single transaction.
  Future<void> saveTransaction(TransactionModel transaction) async {
    await _box.put(transaction.id, transaction);
  }

  /// Saves a list of transactions.
  Future<void> saveTransactions(List<TransactionModel> transactions) async {
    final map = {for (var t in transactions) t.id: t};
    await _box.putAll(map);
  }

  /// Deletes a transaction by id.
  Future<void> deleteTransaction(String id) async {
    await _box.delete(id);
  }

  /// Clears all transactions.
  Future<void> clearAll() async {
    await _box.clear();
  }
}
