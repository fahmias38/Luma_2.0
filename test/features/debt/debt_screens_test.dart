import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:luma_2/core/theme/app_theme.dart';
import 'package:luma_2/features/debt/data/debt_receivable_model.dart';
import 'package:luma_2/features/debt/data/debt_receivable_repository.dart';
import 'package:luma_2/features/debt/presentation/add_payment_screen.dart';
import 'package:luma_2/features/debt/presentation/debt_screen.dart';
import 'package:mocktail/mocktail.dart';

class MockDebtReceivableRepository extends Mock
    implements DebtReceivableRepository {}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  late MockDebtReceivableRepository mockRepo;

  final sampleDebts = [
    DebtReceivableModel(
      id: 'd1',
      userId: 'u1',
      personName: 'Fahri',
      type: 'DEBT',
      amount: 100000,
      paidAmount: 25000,
      date: 1710000000000,
      status: 'UNPAID',
      createdAt: 1710000000000,
      updatedAt: 1710000000000,
    ),
    DebtReceivableModel(
      id: 'r1',
      userId: 'u1',
      personName: 'Nindy',
      type: 'RECEIVABLE',
      amount: 50000,
      paidAmount: 50000,
      date: 1710000000001,
      status: 'PAID',
      createdAt: 1710000000001,
      updatedAt: 1710000000001,
    ),
  ];

  setUp(() {
    mockRepo = MockDebtReceivableRepository();
    when(() => mockRepo.getDebts()).thenReturn(sampleDebts);
    when(() => mockRepo.syncRemoteDebts()).thenAnswer((_) async {});
    when(() => mockRepo.getDebtById('d1')).thenReturn(sampleDebts[0]);
    when(() => mockRepo.getPaymentsForDebt(any())).thenReturn(const []);
  });

  testWidgets('DebtScreen displays summary totals and dual filter chips', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [debtReceivableRepositoryProvider.overrideWithValue(mockRepo)],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const DebtScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Utang & Piutang'), findsOneWidget);
    expect(find.text('Rp 75.000'), findsOneWidget);
    expect(find.text('Fahri'), findsOneWidget);
    expect(find.text('Nindy'), findsOneWidget);

    await tester.tap(find.text('Belum Lunas'));
    await tester.pumpAndSettle();

    expect(find.text('Fahri'), findsOneWidget);
    expect(find.text('Nindy'), findsNothing);
  });

  testWidgets('AddPaymentScreen validates 0 and overpayment before submitting', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [debtReceivableRepositoryProvider.overrideWithValue(mockRepo)],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const AddPaymentScreen(debtId: 'd1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sisa Kewajiban'), findsOneWidget);
    expect(find.text('Rp 75.000'), findsOneWidget);

    // Empty / 0 amount validation
    await tester.tap(find.text('Simpan Pembayaran'));
    await tester.pumpAndSettle();
    expect(find.text('Nominal harus lebih dari 0.'), findsOneWidget);

    // Overpayment > 75.000
    await tester.enterText(find.byType(TextFormField).first, '80000');
    await tester.tap(find.text('Simpan Pembayaran'));
    await tester.pumpAndSettle();
    expect(
      find.text('Nominal melebihi sisa kewajiban (Rp 75.000).'),
      findsOneWidget,
    );
    verifyNever(
      () => mockRepo.addPayment(
        debtId: any(named: 'debtId'),
        amount: any(named: 'amount'),
        paymentDate: any(named: 'paymentDate'),
        note: any(named: 'note'),
      ),
    );
  });
}
