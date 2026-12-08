import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:luma_2/core/storage/sync_status.dart';
import 'package:luma_2/features/debt/data/debt_local_data_source.dart';
import 'package:luma_2/features/debt/data/debt_receivable_model.dart';
import 'package:luma_2/features/debt/data/debt_receivable_repository.dart';
import 'package:luma_2/features/debt/data/debt_remote_data_source.dart';
import 'package:luma_2/features/debt/data/payment_model.dart';
import 'package:luma_2/features/split_bill/data/split_bill_local_data_source.dart';
import 'package:luma_2/features/split_bill/data/split_bill_model.dart';
import 'package:luma_2/features/split_bill/data/split_bill_participant_model.dart';
import 'package:luma_2/features/split_bill/data/split_bill_remote_data_source.dart';
import 'package:luma_2/features/split_bill/data/split_bill_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MockSplitBillRemoteDataSource extends Mock
    implements SplitBillRemoteDataSource {}

class MockDebtRemoteDataSource extends Mock implements DebtRemoteDataSource {}

class MockSupabaseClient extends Mock implements SupabaseClient {}

class MockGoTrueClient extends Mock implements GoTrueClient {}

class MockUser extends Mock implements User {}

class FakeSplitBillModel extends Fake implements SplitBillModel {}

class FakeDebtReceivableModel extends Fake implements DebtReceivableModel {}

class FakePaymentModel extends Fake implements PaymentModel {}

void main() {
  late Directory tempDir;
  late Box<SplitBillModel> splitBillBox;
  late Box<SplitBillParticipantModel> participantBox;
  late Box<DebtReceivableModel> debtBox;
  late Box<PaymentModel> paymentBox;

  late SplitBillLocalDataSource splitLocal;
  late DebtLocalDataSource debtLocal;
  late MockSplitBillRemoteDataSource mockSplitRemote;
  late MockDebtRemoteDataSource mockDebtRemote;
  late MockSupabaseClient mockClient;
  late MockGoTrueClient mockAuth;
  late MockUser mockUser;

  late DebtReceivableRepositoryImpl debtRepository;
  late SplitBillRepositoryImpl splitBillRepository;

  setUpAll(() {
    registerFallbackValue(FakeSplitBillModel());
    registerFallbackValue(FakeDebtReceivableModel());
    registerFallbackValue(FakePaymentModel());
    registerFallbackValue(<SplitBillParticipantModel>[]);
    registerFallbackValue(<SplitBillModel>[]);
  });

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('luma_split_bill_test_');
    Hive.init(tempDir.path);
    if (!Hive.isAdapterRegistered(2)) {
      Hive.registerAdapter(DebtReceivableModelAdapter());
    }
    if (!Hive.isAdapterRegistered(3)) {
      Hive.registerAdapter(PaymentModelAdapter());
    }
    if (!Hive.isAdapterRegistered(4)) {
      Hive.registerAdapter(SplitBillModelAdapter());
    }
    if (!Hive.isAdapterRegistered(5)) {
      Hive.registerAdapter(SplitBillParticipantModelAdapter());
    }

    splitBillBox = await Hive.openBox<SplitBillModel>('test_split_bills');
    participantBox = await Hive.openBox<SplitBillParticipantModel>(
      'test_split_bill_participants',
    );
    debtBox = await Hive.openBox<DebtReceivableModel>('test_sb_debts');
    paymentBox = await Hive.openBox<PaymentModel>('test_sb_payments');

    splitLocal = SplitBillLocalDataSource(
      splitBillBox: splitBillBox,
      participantBox: participantBox,
    );
    debtLocal = DebtLocalDataSource(debtBox: debtBox, paymentBox: paymentBox);
    mockSplitRemote = MockSplitBillRemoteDataSource();
    mockDebtRemote = MockDebtRemoteDataSource();
    mockClient = MockSupabaseClient();
    mockAuth = MockGoTrueClient();
    mockUser = MockUser();

    when(() => mockClient.auth).thenReturn(mockAuth);
    when(() => mockAuth.currentUser).thenReturn(mockUser);
    when(() => mockUser.id).thenReturn('user-1');

    debtRepository = DebtReceivableRepositoryImpl(
      debtLocal,
      mockDebtRemote,
      mockClient,
    );
    splitBillRepository = SplitBillRepositoryImpl(
      splitLocal,
      mockSplitRemote,
      debtRepository,
      mockClient,
    );
  });

  tearDown(() async {
    await splitBillBox.clear();
    await participantBox.clear();
    await debtBox.clear();
    await paymentBox.clear();
    await splitBillBox.close();
    await participantBox.close();
    await debtBox.close();
    await paymentBox.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('calculateEqualShares', () {
    test('assigns remainder to payer for 100.000 split across 3 participants', () {
      final shares = SplitBillRepositoryImpl.calculateEqualShares(
        totalAmount: 100000,
        payerName: 'Fahmi',
        participantNames: ['Fahmi', 'Budi', 'Ani'],
      );

      expect(shares.length, 3);
      final payer = shares.firstWhere((s) => s.isPayer);
      final nonPayers = shares.where((s) => !s.isPayer).toList();

      expect(payer.name, 'Fahmi');
      expect(payer.shareAmount, 33334);
      expect(nonPayers.length, 2);
      expect(nonPayers.every((s) => s.shareAmount == 33333), isTrue);
      expect(shares.fold(0, (sum, s) => sum + s.shareAmount), 100000);
    });

    test('splits evenly when remainder is 0', () {
      final shares = SplitBillRepositoryImpl.calculateEqualShares(
        totalAmount: 100000,
        payerName: 'Budi',
        participantNames: ['Fahmi', 'Budi', 'Ani', 'Siti'],
      );

      expect(shares.every((s) => s.shareAmount == 25000), isTrue);
    });

    test('throws ArgumentError on invalid total, participants, or payer', () {
      expect(
        () => SplitBillRepositoryImpl.calculateEqualShares(
          totalAmount: 0,
          payerName: 'Fahmi',
          participantNames: ['Fahmi', 'Budi'],
        ),
        throwsArgumentError,
      );
      expect(
        () => SplitBillRepositoryImpl.calculateEqualShares(
          totalAmount: 50000,
          payerName: 'Fahmi',
          participantNames: ['Fahmi'],
        ),
        throwsArgumentError,
      );
      expect(
        () => SplitBillRepositoryImpl.calculateEqualShares(
          totalAmount: 50000,
          payerName: 'Charlie',
          participantNames: ['Fahmi', 'Budi'],
        ),
        throwsArgumentError,
      );
    });
  });

  test(
    'createSplitBill persists bill, 3 participants, 2 UNPAID RECEIVABLEs, and validates debt payments',
    () async {
      when(
        () => mockSplitRemote.upsertSplitBill(any()),
      ).thenAnswer((_) async {});
      when(
        () => mockSplitRemote.upsertParticipants(any()),
      ).thenAnswer((_) async {});
      when(() => mockDebtRemote.upsertDebt(any())).thenAnswer((_) async {});
      when(() => mockDebtRemote.upsertPayment(any())).thenAnswer((_) async {});

      final splitBillId = await splitBillRepository.createSplitBill(
        title: 'Makan Bareng',
        totalAmount: 100000,
        payerName: 'Fahmi',
        participantNames: ['Fahmi', 'Budi', 'Ani'],
        date: 1710000000000,
      );

      final savedBill = splitBillRepository.getSplitBillById(splitBillId);
      expect(savedBill, isNotNull);
      expect(savedBill!.title, 'Makan Bareng');
      expect(savedBill.totalAmount, 100000);
      expect(savedBill.payerName, 'Fahmi');
      expect(savedBill.syncStatus, SyncStatus.synced);

      final savedParticipants = splitBillRepository.getParticipantsForBill(
        splitBillId,
      );
      expect(savedParticipants.length, 3);
      final payer = savedParticipants.firstWhere((p) => p.isPayer);
      final friends = savedParticipants.where((p) => !p.isPayer).toList();
      expect(payer.shareAmount, 33334);
      expect(payer.debtReceivableId, isNull);
      expect(friends.length, 2);
      expect(friends.every((p) => p.shareAmount == 33333), isTrue);
      expect(friends.every((p) => p.debtReceivableId != null), isTrue);

      final debts = debtRepository.getDebts();
      expect(debts.length, 2);
      for (final d in debts) {
        expect(d.type, 'RECEIVABLE');
        expect(d.source, 'SPLIT_BILL');
        expect(d.status, 'UNPAID');
        expect(d.splitBillId, splitBillId);
        expect(d.amount, 33333);
        expect(d.description, 'Split Bill: Makan Bareng');
      }

      // Validate payment enforcement on a split-bill-generated receivable.
      final targetDebtId = debts.first.id;
      await expectLater(
        () => debtRepository.addPayment(
          debtId: targetDebtId,
          amount: 0,
          paymentDate: 1710000001000,
        ),
        throwsArgumentError,
      );
      await expectLater(
        () => debtRepository.addPayment(
          debtId: targetDebtId,
          amount: 40000,
          paymentDate: 1710000001000,
        ),
        throwsArgumentError,
      );

      await debtRepository.addPayment(
        debtId: targetDebtId,
        amount: 10000,
        paymentDate: 1710000001000,
      );
      var updated = debtRepository.getDebtById(targetDebtId)!;
      expect(updated.remainingAmount, 23333);
      expect(updated.status, 'UNPAID');

      await debtRepository.addPayment(
        debtId: targetDebtId,
        amount: 23333,
        paymentDate: 1710000002000,
      );
      updated = debtRepository.getDebtById(targetDebtId)!;
      expect(updated.remainingAmount, 0);
      expect(updated.status, 'PAID');
    },
  );

  test(
    'offline createSplitBill queues pendingUpsert and syncRemoteSplitBills replays it',
    () async {
      when(
        () => mockSplitRemote.upsertSplitBill(any()),
      ).thenThrow(Exception('Offline'));
      when(
        () => mockDebtRemote.upsertDebt(any()),
      ).thenThrow(Exception('Offline'));

      final splitBillId = await splitBillRepository.createSplitBill(
        title: 'Ngopi',
        totalAmount: 60000,
        payerName: 'Fahmi',
        participantNames: ['Fahmi', 'Budi'],
        date: 1710000000000,
      );

      expect(
        splitBillRepository.getSplitBillById(splitBillId)?.syncStatus,
        SyncStatus.pendingUpsert,
      );
      expect(
        splitBillRepository
            .getParticipantsForBill(splitBillId)
            .every((p) => p.syncStatus == SyncStatus.pendingUpsert),
        isTrue,
      );

      // Reconnect and sync.
      when(
        () => mockSplitRemote.upsertSplitBills(any()),
      ).thenAnswer((_) async {});
      when(
        () => mockSplitRemote.upsertParticipants(any()),
      ).thenAnswer((_) async {});
      when(
        () => mockSplitRemote.fetchSplitBills('user-1'),
      ).thenAnswer((_) async => []);
      when(
        () => mockSplitRemote.fetchParticipantsForBillIds(any()),
      ).thenAnswer((_) async => []);

      await splitBillRepository.syncRemoteSplitBills();

      verify(() => mockSplitRemote.upsertSplitBills(any())).called(1);
      verify(() => mockSplitRemote.upsertParticipants(any())).called(1);
      expect(
        splitBillRepository.getSplitBillById(splitBillId)?.syncStatus,
        SyncStatus.synced,
      );
      expect(
        splitBillRepository
            .getParticipantsForBill(splitBillId)
            .every((p) => p.syncStatus == SyncStatus.synced),
        isTrue,
      );
    },
  );
}
