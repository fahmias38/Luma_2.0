import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:luma_2/core/storage/sync_status.dart';
import 'package:luma_2/features/debt/data/debt_local_data_source.dart';
import 'package:luma_2/features/debt/data/debt_receivable_model.dart';
import 'package:luma_2/features/debt/data/debt_receivable_repository.dart';
import 'package:luma_2/features/debt/data/debt_remote_data_source.dart';
import 'package:luma_2/features/debt/data/payment_model.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MockDebtRemoteDataSource extends Mock implements DebtRemoteDataSource {}

class MockSupabaseClient extends Mock implements SupabaseClient {}

class MockGoTrueClient extends Mock implements GoTrueClient {}

class MockUser extends Mock implements User {}

class FakeDebtReceivableModel extends Fake implements DebtReceivableModel {}

class FakePaymentModel extends Fake implements PaymentModel {}

void main() {
  late Directory tempDir;
  late Box<DebtReceivableModel> debtBox;
  late Box<PaymentModel> paymentBox;
  late DebtLocalDataSource localDataSource;
  late MockDebtRemoteDataSource mockRemote;
  late MockSupabaseClient mockClient;
  late MockGoTrueClient mockAuth;
  late MockUser mockUser;
  late DebtReceivableRepositoryImpl repository;

  setUpAll(() {
    registerFallbackValue(FakeDebtReceivableModel());
    registerFallbackValue(FakePaymentModel());
  });

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('luma_debt_repo_test_');
    Hive.init(tempDir.path);
    if (!Hive.isAdapterRegistered(2)) {
      Hive.registerAdapter(DebtReceivableModelAdapter());
    }
    if (!Hive.isAdapterRegistered(3)) {
      Hive.registerAdapter(PaymentModelAdapter());
    }
    debtBox = await Hive.openBox<DebtReceivableModel>('test_debts');
    paymentBox = await Hive.openBox<PaymentModel>('test_payments');

    localDataSource = DebtLocalDataSource(
      debtBox: debtBox,
      paymentBox: paymentBox,
    );
    mockRemote = MockDebtRemoteDataSource();
    mockClient = MockSupabaseClient();
    mockAuth = MockGoTrueClient();
    mockUser = MockUser();

    when(() => mockClient.auth).thenReturn(mockAuth);
    when(() => mockAuth.currentUser).thenReturn(mockUser);
    when(() => mockUser.id).thenReturn('user-1');

    repository = DebtReceivableRepositoryImpl(
      localDataSource,
      mockRemote,
      mockClient,
    );
  });

  tearDown(() async {
    await debtBox.clear();
    await paymentBox.clear();
    await debtBox.close();
    await paymentBox.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  DebtReceivableModel buildDebt({
    String id = '',
    String personName = 'Fahri',
    String type = 'DEBT',
    int amount = 100000,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return DebtReceivableModel(
      id: id,
      userId: 'user-1',
      personName: personName,
      type: type,
      amount: amount,
      date: now,
      createdAt: now,
      updatedAt: now,
    );
  }

  test('insertDebt saves offline as pendingUpsert when remote fails', () async {
    when(() => mockRemote.upsertDebt(any())).thenThrow(Exception('Offline'));

    final id = await repository.insertDebt(buildDebt(id: 'd-1'));

    expect(id, 'd-1');
    final saved = repository.getDebtById('d-1');
    expect(saved, isNotNull);
    expect(saved!.paidAmount, 0);
    expect(saved.status, 'UNPAID');
    expect(saved.syncStatus, SyncStatus.pendingUpsert);
  });

  test('addPayment handles partial and full payments, and rejects invalid amounts', () async {
    when(() => mockRemote.upsertDebt(any())).thenAnswer((_) async {});
    when(() => mockRemote.upsertPayment(any())).thenAnswer((_) async {});

    await repository.insertDebt(buildDebt(id: 'd-pay', amount: 100000));

    // Reject 0 or negative payment
    await expectLater(
      () => repository.addPayment(
        debtId: 'd-pay',
        amount: 0,
        paymentDate: 1710000000000,
      ),
      throwsArgumentError,
    );

    // Partial payment: 40.000
    await repository.addPayment(
      debtId: 'd-pay',
      amount: 40000,
      paymentDate: 1710000001000,
      note: 'Cicilan 1',
    );
    var debt = repository.getDebtById('d-pay')!;
    expect(debt.paidAmount, 40000);
    expect(debt.remainingAmount, 60000);
    expect(debt.status, 'UNPAID');

    // Reject overpayment: 70.000 > remaining 60.000
    await expectLater(
      () => repository.addPayment(
        debtId: 'd-pay',
        amount: 70000,
        paymentDate: 1710000002000,
      ),
      throwsArgumentError,
    );

    // Full remaining payment: 60.000 -> flips to PAID
    await repository.addPayment(
      debtId: 'd-pay',
      amount: 60000,
      paymentDate: 1710000003000,
      note: 'Pelunasan',
    );
    debt = repository.getDebtById('d-pay')!;
    expect(debt.paidAmount, 100000);
    expect(debt.remainingAmount, 0);
    expect(debt.status, 'PAID');
    expect(repository.getPaymentsForDebt('d-pay').length, 2);
  });

  test('deleteDebt cascades payments locally and replays pendingDelete on sync', () async {
    when(() => mockRemote.upsertDebt(any())).thenAnswer((_) async {});
    when(() => mockRemote.upsertPayment(any())).thenAnswer((_) async {});
    when(() => mockRemote.deletePaymentsForDebt('d-del'))
        .thenThrow(Exception('Offline'));

    await repository.insertDebt(buildDebt(id: 'd-del', amount: 50000));
    await repository.addPayment(
      debtId: 'd-del',
      amount: 20000,
      paymentDate: 1710000001000,
    );

    // Offline delete: hidden from active queries, payments removed, pendingDelete queued
    await repository.deleteDebt('d-del');
    expect(repository.getDebtById('d-del'), isNull);
    expect(repository.getDebts(), isEmpty);
    expect(repository.getPaymentsForDebt('d-del'), isEmpty);
    expect(debtBox.get('d-del')?.syncStatus, SyncStatus.pendingDelete);

    // Back online: syncRemoteDebts replays delete and clears tombstone
    when(() => mockRemote.deletePaymentsForDebt('d-del'))
        .thenAnswer((_) async {});
    when(() => mockRemote.deleteDebt('d-del')).thenAnswer((_) async {});
    when(() => mockRemote.fetchDebts('user-1')).thenAnswer((_) async => []);
    when(() => mockRemote.fetchPaymentsForDebtIds(any()))
        .thenAnswer((_) async => []);

    await repository.syncRemoteDebts();

    verify(() => mockRemote.deletePaymentsForDebt('d-del')).called(2);
    verify(() => mockRemote.deleteDebt('d-del')).called(1);
    expect(debtBox.get('d-del'), isNull);
  });
}
