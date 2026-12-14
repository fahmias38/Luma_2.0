import 'package:hive_flutter/hive_flutter.dart';
import '../../../../core/constants/app_constants.dart';
import 'transaction_model.dart';

class TransactionLocalDataSource {
  TransactionLocalDataSource();

  Box<TransactionModel> get _box =>
      Hive.box<TransactionModel>(AppConstants.transactionsBox);

  static Future<void> init() async {
    if (!Hive.isBoxOpen(AppConstants.transactionsBox)) {
      await Hive.openBox<TransactionModel>(AppConstants.transactionsBox);
    }
  }

  List<TransactionModel> getAllTransactions() {
    return _box.values.toList()..sort((a, b) => b.date.compareTo(a.date));
  }

  Stream<BoxEvent> watchTransactions() {
    return _box.watch();
  }

  Future<void> saveTransaction(TransactionModel transaction) async {
    await _box.put(transaction.id, transaction);
  }

  Future<void> saveTransactions(List<TransactionModel> transactions) async {
    final map = {for (var t in transactions) t.id: t};
    await _box.putAll(map);
  }

  Future<void> deleteTransaction(String id) async {
    await _box.delete(id);
  }

  Future<void> clearAll() async {
    await _box.clear();
  }
}
