import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:luma_2/core/theme/app_theme.dart';
import 'package:luma_2/features/transaction/data/transaction_model.dart';
import 'package:luma_2/features/transaction/data/transaction_repository.dart';
import 'package:luma_2/features/transaction/presentation/transaction_screen.dart';
import 'package:mocktail/mocktail.dart';

class _MockTransactionRepository extends Mock
    implements TransactionRepository {}

class _FakeTransactionModel extends Fake implements TransactionModel {}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
    registerFallbackValue(_FakeTransactionModel());
  });

  late _MockTransactionRepository mockRepo;
  late List<TransactionModel> items;

  setUp(() {
    mockRepo = _MockTransactionRepository();
    final now = DateTime.now();
    final yesterday = now.subtract(const Duration(days: 1));
    items = [
      TransactionModel(
        id: 'tx-1',
        userId: 'u1',
        type: 'INCOME',
        amount: 20000,
        category: 'Uang Saku',
        wallet: 'Tunai / Cash',
        note: 'Uang Saku',
        date: DateTime(
          yesterday.year,
          yesterday.month,
          yesterday.day,
          17,
          30,
        ).millisecondsSinceEpoch,
      ),
      TransactionModel(
        id: 'tx-2',
        userId: 'u1',
        type: 'EXPENSE',
        amount: 10000,
        category: 'Makanan',
        wallet: 'Tunai / Cash',
        note: 'geprek',
        date: DateTime(
          now.year,
          now.month,
          now.day,
          20,
          33,
        ).millisecondsSinceEpoch,
      ),
    ];

    when(() => mockRepo.getTransactions()).thenAnswer((_) => items);
    when(() => mockRepo.syncRemoteTransactions()).thenAnswer((_) async {});
  });

  Widget buildSubject() {
    return ProviderScope(
      overrides: [
        transactionRepositoryProvider.overrideWithValue(mockRepo),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: const TransactionScreen(),
      ),
    );
  }

  testWidgets('renders Riwayat Transaksi UI, summary, and grouped items', (
    tester,
  ) async {
    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();

    expect(find.text('Riwayat Transaksi'), findsOneWidget);
    expect(find.text('Cari transaksi...'), findsOneWidget);
    expect(find.text('Semua'), findsOneWidget);
    expect(find.text('Pemasukan'), findsNWidgets(2));
    expect(find.text('Pengeluaran'), findsNWidgets(2));
    expect(find.text('-Rp 10.000'), findsNWidgets(2));
    expect(find.text('+Rp 20.000'), findsWidgets);
    expect(find.text('geprek'), findsOneWidget);
    expect(find.text('Uang Saku'), findsNWidgets(2));
  });

  testWidgets('tapping transaction opens Detail dialog then Edit dialog', (
    tester,
  ) async {
    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();

    await tester.tap(find.text('geprek'));
    await tester.pumpAndSettle();

    expect(find.text('Detail Transaksi'), findsOneWidget);
    expect(find.text('-Rp 10.000'), findsWidgets);
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Hapus'), findsOneWidget);

    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    expect(find.text('Edit Transaksi'), findsOneWidget);
    expect(find.text('Simpan'), findsOneWidget);
  });

  testWidgets('tapping FAB opens Tambah Transaksi dialog', (tester) async {
    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    expect(find.text('Tambah Transaksi'), findsOneWidget);
    expect(find.text('Jumlah Nominal (Rp)'), findsOneWidget);
    expect(find.text('Simpan'), findsOneWidget);
  });
}
