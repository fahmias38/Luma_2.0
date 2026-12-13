import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luma_2/features/transaction/data/transaction_model.dart';
import 'package:luma_2/features/transaction/data/transaction_repository.dart';
import 'package:luma_2/features/transaction/presentation/transaction_notifier.dart';
import 'package:mocktail/mocktail.dart';

class MockTransactionRepository extends Mock implements TransactionRepository {}

class FakeTransactionModel extends Fake implements TransactionModel {}

void main() {
  setUpAll(() {
    registerFallbackValue(FakeTransactionModel());
  });

  late MockTransactionRepository mockRepo;
  late ProviderContainer container;

  final sampleTransactions = [
    TransactionModel(
      id: '1',
      userId: 'u1',
      type: 'INCOME',
      amount: 1000000,
      category: 'Gaji',
      wallet: 'Transfer Bank',
      note: 'Gaji bulanan',
      date: 1710000000000,
    ),
    TransactionModel(
      id: '2',
      userId: 'u1',
      type: 'EXPENSE',
      amount: 50000,
      category: 'Makanan',
      wallet: 'Tunai / Cash',
      note: 'Makan siang',
      date: 1710000000001,
    ),
  ];

  setUp(() {
    mockRepo = MockTransactionRepository();
    when(() => mockRepo.getTransactions()).thenReturn(sampleTransactions);
    when(() => mockRepo.syncRemoteTransactions()).thenAnswer((_) async {});

    container = ProviderContainer(
      overrides: [
        transactionRepositoryProvider.overrideWithValue(mockRepo),
      ],
    );
  });

  tearDown(() {
    container.dispose();
  });

  test('initial state loads transactions and calculates totals correctly', () {
    final state = container.read(transactionNotifierProvider);
    expect(state.transactions.length, 2);
    expect(state.totalIncome, 1000000);
    expect(state.totalExpense, 50000);
    expect(state.netBalance, 950000);
  });

  test('filtering transactions works as expected', () {
    final notifier = container.read(transactionNotifierProvider.notifier);

    notifier.setFilter(TransactionFilter.income);
    var state = container.read(transactionNotifierProvider);
    expect(state.filteredTransactions.length, 1);
    expect(state.filteredTransactions.first.type, 'INCOME');

    notifier.setFilter(TransactionFilter.expense);
    state = container.read(transactionNotifierProvider);
    expect(state.filteredTransactions.length, 1);
    expect(state.filteredTransactions.first.type, 'EXPENSE');

    notifier.setFilter(TransactionFilter.all);
    state = container.read(transactionNotifierProvider);
    expect(state.filteredTransactions.length, 2);

    notifier.setSearchQuery('makan');
    state = container.read(transactionNotifierProvider);
    expect(state.filteredTransactions.length, 1);
    expect(state.filteredTransactions.first.category, 'Makanan');

    notifier.setSearchQuery('');
    final firstDate = DateTime.fromMillisecondsSinceEpoch(
      sampleTransactions.first.date,
    );
    notifier.setSelectedDate(firstDate);
    state = container.read(transactionNotifierProvider);
    expect(state.filteredTransactions.length, 2);

    notifier.setSelectedDate(DateTime(2030, 1, 1));
    state = container.read(transactionNotifierProvider);
    expect(state.filteredTransactions, isEmpty);
    expect(state.summaryIncome, 0);
    expect(state.summaryExpense, 0);

    notifier.setSelectedDate(null);
    state = container.read(transactionNotifierProvider);
    expect(state.filteredTransactions.length, 2);
  });

  test('addTransaction calls repository addTransaction', () async {
    when(() => mockRepo.addTransaction(any())).thenAnswer((_) async {});
    when(() => mockRepo.getTransactions()).thenReturn([
      ...sampleTransactions,
      TransactionModel(
        id: '3',
        userId: 'u1',
        type: 'INCOME',
        amount: 200000,
        category: 'Bonus',
        wallet: 'Transfer Bank',
        note: 'Bonus',
        date: 1710000000002,
      ),
    ]);

    await container.read(transactionNotifierProvider.notifier).addTransaction(
          type: 'INCOME',
          amount: 200000,
          category: 'Bonus',
          wallet: 'Transfer Bank',
          note: 'Bonus',
          date: 1710000000002,
        );

    verify(() => mockRepo.addTransaction(any())).called(1);
    final state = container.read(transactionNotifierProvider);
    expect(state.transactions.length, 3);
  });
}
