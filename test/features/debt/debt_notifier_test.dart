import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luma_2/features/debt/data/debt_receivable_model.dart';
import 'package:luma_2/features/debt/data/debt_receivable_repository.dart';
import 'package:luma_2/features/debt/data/payment_model.dart';
import 'package:luma_2/features/debt/presentation/debt_notifier.dart';
import 'package:mocktail/mocktail.dart';

class MockDebtReceivableRepository extends Mock
    implements DebtReceivableRepository {}

class FakeDebtReceivableModel extends Fake implements DebtReceivableModel {}

void main() {
  setUpAll(() {
    registerFallbackValue(FakeDebtReceivableModel());
  });

  late MockDebtReceivableRepository mockRepo;
  late ProviderContainer container;

  final sampleDebts = [
    DebtReceivableModel(
      id: 'd1',
      userId: 'u1',
      personName: 'Budi',
      type: 'DEBT',
      amount: 100000,
      paidAmount: 25000,
      date: 1710000000000,
      status: 'UNPAID',
      createdAt: 1710000000000,
      updatedAt: 1710000000000,
    ),
    DebtReceivableModel(
      id: 'd2',
      userId: 'u1',
      personName: 'Ani',
      type: 'DEBT',
      amount: 50000,
      paidAmount: 50000,
      date: 1710000000001,
      status: 'PAID',
      createdAt: 1710000000001,
      updatedAt: 1710000000001,
    ),
    DebtReceivableModel(
      id: 'r1',
      userId: 'u1',
      personName: 'Siti',
      type: 'RECEIVABLE',
      amount: 200000,
      paidAmount: 50000,
      date: 1710000000002,
      source: 'SPLIT_BILL',
      status: 'UNPAID',
      createdAt: 1710000000002,
      updatedAt: 1710000000002,
    ),
  ];

  setUp(() {
    mockRepo = MockDebtReceivableRepository();
    when(() => mockRepo.getDebts()).thenReturn(sampleDebts);
    when(() => mockRepo.syncRemoteDebts()).thenAnswer((_) async {});
    when(() => mockRepo.getPaymentsForDebt(any())).thenReturn(const []);

    container = ProviderContainer(
      overrides: [debtReceivableRepositoryProvider.overrideWithValue(mockRepo)],
    );
  });

  tearDown(() {
    container.dispose();
  });

  test('computes unpaid debt and receivable totals correctly', () {
    final state = container.read(debtNotifierProvider);
    expect(state.allItems.length, 3);
    expect(state.totalUnpaidDebt, 75000);
    expect(state.totalUnpaidReceivable, 150000);
  });

  test('dual filtering by type and status filters items accurately', () {
    final notifier = container.read(debtNotifierProvider.notifier);

    notifier.setTypeFilter(DebtFilter.debt);
    expect(container.read(debtNotifierProvider).filteredItems.length, 2);

    notifier.setStatusFilter(DebtStatusFilter.unpaid);
    var filtered = container.read(debtNotifierProvider).filteredItems;
    expect(filtered.length, 1);
    expect(filtered.first.id, 'd1');

    notifier.setStatusFilter(DebtStatusFilter.paid);
    filtered = container.read(debtNotifierProvider).filteredItems;
    expect(filtered.length, 1);
    expect(filtered.first.id, 'd2');

    notifier.setTypeFilter(DebtFilter.receivable);
    notifier.setStatusFilter(DebtStatusFilter.all);
    filtered = container.read(debtNotifierProvider).filteredItems;
    expect(filtered.length, 1);
    expect(filtered.first.id, 'r1');
  });

  test('addPayment updates state and debtDetailProvider reactively', () async {
    final updatedList = [
      sampleDebts[0].copyWith(paidAmount: 100000, status: 'PAID'),
      sampleDebts[1],
      sampleDebts[2],
    ];
    final payments = [
      const PaymentModel(
        id: 'p1',
        debtReceivableId: 'd1',
        amount: 75000,
        paymentDate: 1710000005000,
        note: 'Lunas',
        createdAt: 1710000005000,
      ),
    ];

    when(
      () => mockRepo.addPayment(
        debtId: 'd1',
        amount: 75000,
        paymentDate: 1710000005000,
        note: 'Lunas',
      ),
    ).thenAnswer((_) async {});
    when(() => mockRepo.getPaymentsForDebt('d1')).thenReturn(payments);

    final notifier = container.read(debtNotifierProvider.notifier);
    when(() => mockRepo.getDebts()).thenReturn(updatedList);

    final ok = await notifier.addPayment(
      debtId: 'd1',
      amount: 75000,
      paymentDate: 1710000005000,
      note: 'Lunas',
    );

    expect(ok, isTrue);
    final detail = container.read(debtDetailProvider('d1'));
    expect(detail, isNotNull);
    expect(detail!.debt.isPaid, isTrue);
    expect(detail.remainingAmount, 0);
    expect(detail.payments.length, 1);
  });

  test('addPayment sets errorMessage and returns false when repository throws', () async {
    when(
      () => mockRepo.addPayment(
        debtId: 'd1',
        amount: 999999,
        paymentDate: any(named: 'paymentDate'),
        note: any(named: 'note'),
      ),
    ).thenThrow(ArgumentError('Nominal pembayaran melebihi sisa kewajiban.'));

    final ok = await container
        .read(debtNotifierProvider.notifier)
        .addPayment(debtId: 'd1', amount: 999999, paymentDate: 1710000005000);

    expect(ok, isFalse);
    expect(
      container.read(debtNotifierProvider).errorMessage,
      'Nominal pembayaran melebihi sisa kewajiban.',
    );
  });
}
