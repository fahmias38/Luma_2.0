import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:luma_2/core/constants/app_constants.dart';
import 'package:luma_2/features/debt/data/debt_receivable_model.dart';
import 'package:luma_2/features/statistics/data/statistics_repository.dart';
import 'package:luma_2/features/transaction/data/transaction_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final tempDir = await Directory.systemTemp.createTemp();
    
    // Mock path provider
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall methodCall) async {
      if (methodCall.method == 'getApplicationDocumentsDirectory') {
        return tempDir.path;
      }
      return null;
    });

    await Hive.initFlutter(tempDir.path);
    Hive.registerAdapter(TransactionModelAdapter());
    Hive.registerAdapter(DebtReceivableModelAdapter());
  });

  setUp(() async {
    await Hive.openBox<TransactionModel>(AppConstants.transactionsBox);
    await Hive.openBox<DebtReceivableModel>(AppConstants.debtReceivablesBox);
  });

  tearDown(() async {
    await Hive.box<TransactionModel>(AppConstants.transactionsBox).clear();
    await Hive.box<DebtReceivableModel>(AppConstants.debtReceivablesBox).clear();
  });

  test('StatisticsRepository calculates top category and expenses correctly', () async {
    // Arrange
    final txBox = Hive.box<TransactionModel>(AppConstants.transactionsBox);
    final debtBox = Hive.box<DebtReceivableModel>(AppConstants.debtReceivablesBox);

    final now = DateTime(2026, 12, 10);
    final targetMonthMillis = now.millisecondsSinceEpoch;
    final otherMonthMillis = DateTime(2026, 11, 10).millisecondsSinceEpoch;

    // 1. Regular Expense (target month): Makanan = 50.000
    await txBox.put('t1', TransactionModel(
      id: 't1', userId: 'u1', type: 'EXPENSE', amount: 50000, category: 'Makanan', wallet: 'Cash', note: '', date: targetMonthMillis
    ));
    
    // 2. Regular Expense (target month): Makanan = 20.000 (Total Makanan = 70.000)
    await txBox.put('t2', TransactionModel(
      id: 't2', userId: 'u1', type: 'EXPENSE', amount: 20000, category: 'Makanan', wallet: 'Cash', note: '', date: targetMonthMillis
    ));

    // 3. Regular Expense (target month): Transportasi = 30.000
    await txBox.put('t3', TransactionModel(
      id: 't3', userId: 'u1', type: 'EXPENSE', amount: 30000, category: 'Transportasi', wallet: 'Cash', note: '', date: targetMonthMillis
    ));

    // 4. Regular Expense (OTHER month, should be ignored)
    await txBox.put('t4', TransactionModel(
      id: 't4', userId: 'u1', type: 'EXPENSE', amount: 999999, category: 'Hiburan', wallet: 'Cash', note: '', date: otherMonthMillis
    ));

    // 5. Debt Paid (target month, counts as 'Utang' expense): 40.000
    await debtBox.put('d1', DebtReceivableModel(
      id: 'd1', userId: 'u1', personName: 'Andi', type: 'DEBT', amount: 100000, paidAmount: 40000, description: '', status: 'UNPAID', date: targetMonthMillis, createdAt: 0, updatedAt: 0
    ));

    // 6. New Receivable (target month, counts as 'Piutang' expense): 100.000
    await debtBox.put('d2', DebtReceivableModel(
      id: 'd2', userId: 'u1', personName: 'Budi', type: 'RECEIVABLE', amount: 100000, paidAmount: 0, description: '', status: 'UNPAID', date: targetMonthMillis, createdAt: 0, updatedAt: 0
    ));

    final container = ProviderContainer();
    final repository = container.read(statisticsRepositoryProvider);

    // Act
    final data = repository.getStatisticsForMonth(now.year, now.month);

    // Assert
    // Total Expense = 70k (Makanan) + 30k (Transport) + 40k (Utang) + 100k (Piutang) = 240.000
    expect(data.totalExpense, 240000);
    
    // Top category should be 'Piutang' (100.000)
    expect(data.topCategoryName, 'Piutang');
    expect(data.topCategoryAmount, 100000);

    // Verify sorting (Piutang: 100k, Makanan: 70k, Utang: 40k, Transport: 30k)
    expect(data.categoryBreakdown[0].key, 'Piutang');
    expect(data.categoryBreakdown[1].key, 'Makanan');
    expect(data.categoryBreakdown[1].value, 70000);
    expect(data.categoryBreakdown[2].key, 'Utang');
    expect(data.categoryBreakdown[3].key, 'Transportasi');
  });
}
