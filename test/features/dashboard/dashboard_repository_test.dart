import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:luma_2/core/constants/app_constants.dart';
import 'package:luma_2/features/dashboard/data/dashboard_repository.dart';
import 'package:luma_2/features/debt/data/debt_receivable_model.dart';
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

  test('DashboardRepository calculates all-time balance correctly', () async {
    // Arrange
    final txBox = Hive.box<TransactionModel>(AppConstants.transactionsBox);
    final debtBox = Hive.box<DebtReceivableModel>(AppConstants.debtReceivablesBox);

    // 1. Income: 100.000
    await txBox.put('t1', TransactionModel(
      id: 't1', userId: 'u1', type: 'INCOME', amount: 100000, category: 'Gaji', wallet: 'Cash', note: '', date: 0
    ));
    
    // 2. Expense: 30.000
    await txBox.put('t2', TransactionModel(
      id: 't2', userId: 'u1', type: 'EXPENSE', amount: 30000, category: 'Makanan', wallet: 'Cash', note: '', date: 0
    ));

    // 3. Receivable Out (Piutang dipinjamkan): 50.000 (belum dibayar)
    await debtBox.put('d1', DebtReceivableModel(
      id: 'd1', userId: 'u1', personName: 'Andi', type: 'RECEIVABLE', amount: 50000, paidAmount: 0, description: '', status: 'UNPAID', date: 0, createdAt: 0, updatedAt: 0
    ));

    // 4. Receivable Paid (Piutang dibayar): 20.000 dari utang lain
    await debtBox.put('d2', DebtReceivableModel(
      id: 'd2', userId: 'u1', personName: 'Budi', type: 'RECEIVABLE', amount: 20000, paidAmount: 20000, description: '', status: 'PAID', date: 0, createdAt: 0, updatedAt: 0
    ));

    final container = ProviderContainer();
    final repository = container.read(dashboardRepositoryProvider);

    // Act
    final stream = repository.watchDashboardData(currentMonthOnly: false);
    final data = await stream.first;

    // Assert
    // Balance = (Income 100000 + Paid Receivables 20000) - (Expense 30000 + Receivables Out 70000) = 20000
    expect(data.balance, 20000);
  });
}
