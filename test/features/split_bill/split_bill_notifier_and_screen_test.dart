import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:luma_2/core/router/app_router.dart';
import 'package:luma_2/core/theme/app_theme.dart';
import 'package:luma_2/features/debt/data/debt_receivable_model.dart';
import 'package:luma_2/features/debt/data/debt_receivable_repository.dart';
import 'package:luma_2/features/debt/presentation/debt_screen.dart';
import 'package:luma_2/features/split_bill/data/split_bill_repository.dart';
import 'package:luma_2/features/split_bill/presentation/split_bill_notifier.dart';
import 'package:luma_2/features/split_bill/presentation/split_bill_screen.dart';
import 'package:mocktail/mocktail.dart';

class MockSplitBillRepository extends Mock implements SplitBillRepository {}

class MockDebtReceivableRepository extends Mock
    implements DebtReceivableRepository {}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  group('SplitBillNotifier', () {
    late MockSplitBillRepository mockSplitRepo;
    late MockDebtReceivableRepository mockDebtRepo;
    late ProviderContainer container;

    setUp(() {
      mockSplitRepo = MockSplitBillRepository();
      mockDebtRepo = MockDebtReceivableRepository();
      when(() => mockDebtRepo.getDebts()).thenReturn(const []);
      when(() => mockDebtRepo.syncRemoteDebts()).thenAnswer((_) async {});

      container = ProviderContainer(
        overrides: [
          splitBillRepositoryProvider.overrideWithValue(mockSplitRepo),
          debtReceivableRepositoryProvider.overrideWithValue(mockDebtRepo),
        ],
      );
    });

    tearDown(() {
      container.dispose();
    });

    test('validates wizard steps and computes remainder split correctly', () {
      final notifier = container.read(splitBillNotifierProvider.notifier);

      expect(notifier.proceedFromStep1(), isFalse);
      expect(
        container.read(splitBillNotifierProvider).errorMessage,
        'Judul Split Bill tidak boleh kosong.',
      );

      notifier.setTitle('Makan Bareng');
      notifier.setTotalAmount(100000);
      expect(notifier.addParticipant('Fahmi'), isTrue);
      expect(notifier.addParticipant('fahmi'), isFalse); // duplicate check
      expect(notifier.addParticipant('Budi'), isTrue);
      expect(notifier.addParticipant('Ani'), isTrue);

      expect(notifier.proceedFromStep1(), isTrue);
      expect(container.read(splitBillNotifierProvider).currentStep, 2);

      notifier.selectPayer('Fahmi');
      expect(notifier.proceedFromStep2(), isTrue);

      final step3 = container.read(splitBillNotifierProvider);
      expect(step3.currentStep, 3);
      expect(step3.calculation, isNotNull);
      expect(step3.calculation!.participants[0].shareAmount, 33334);
      expect(step3.calculation!.participants[1].shareAmount, 33333);
      expect(step3.calculation!.participants[2].shareAmount, 33333);
      expect(step3.calculation!.settlementItems.length, 2);
      expect(step3.calculation!.totalReceivable, 66666);
    });
  });

  group('SplitBillScreen 4-Step Wizard', () {
    late MockSplitBillRepository mockSplitRepo;
    late MockDebtReceivableRepository mockDebtRepo;

    setUp(() {
      mockSplitRepo = MockSplitBillRepository();
      mockDebtRepo = MockDebtReceivableRepository();
      when(() => mockDebtRepo.getDebts()).thenReturn(const []);
      when(() => mockDebtRepo.syncRemoteDebts()).thenAnswer((_) async {});
    });

    testWidgets(
      'walks through all 4 steps and navigates to DebtScreen with generated receivables',
      (tester) async {
        final generatedDebts = [
          DebtReceivableModel(
            id: 'r-1',
            userId: 'u1',
            personName: 'Budi',
            type: 'RECEIVABLE',
            amount: 33333,
            date: 1710000000000,
            source: 'SPLIT_BILL',
            splitBillId: 'sb-1',
            status: 'UNPAID',
            createdAt: 1710000000000,
            updatedAt: 1710000000000,
          ),
          DebtReceivableModel(
            id: 'r-2',
            userId: 'u1',
            personName: 'Ani',
            type: 'RECEIVABLE',
            amount: 33333,
            date: 1710000000000,
            source: 'SPLIT_BILL',
            splitBillId: 'sb-1',
            status: 'UNPAID',
            createdAt: 1710000000000,
            updatedAt: 1710000000000,
          ),
        ];

        when(
          () => mockSplitRepo.createSplitBill(
            title: 'Makan Bareng',
            totalAmount: 100000,
            payerName: 'Fahmi',
            participantNames: ['Fahmi', 'Budi', 'Ani'],
            date: any(named: 'date'),
          ),
        ).thenAnswer((_) async {
          when(() => mockDebtRepo.getDebts()).thenReturn(generatedDebts);
          return 'sb-1';
        });

        final router = GoRouter(
          initialLocation: '/split-bill',
          routes: [
            GoRoute(
              path: '/debts',
              name: AppRoutes.debts,
              builder: (context, state) => const DebtScreen(),
            ),
            GoRoute(
              path: '/split-bill',
              name: AppRoutes.splitBill,
              builder: (context, state) => const SplitBillScreen(),
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              splitBillRepositoryProvider.overrideWithValue(mockSplitRepo),
              debtReceivableRepositoryProvider.overrideWithValue(mockDebtRepo),
            ],
            child: MaterialApp.router(
              theme: AppTheme.lightTheme,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Step 1: Setup
        expect(find.text('Langkah 1 dari 4'), findsOneWidget);
        await tester.enterText(
          find.widgetWithText(TextField, 'Nama / Judul'),
          'Makan Bareng',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Total Tagihan (Rp)'),
          '100000',
        );

        final participantInput = find.widgetWithText(TextField, 'Nama peserta');
        final addButton = find.byIcon(Icons.add);

        for (final name in ['Fahmi', 'Budi', 'Ani']) {
          await tester.enterText(participantInput, name);
          await tester.tap(addButton);
          await tester.pumpAndSettle();
        }

        expect(find.text('Peserta (3)'), findsOneWidget);

        await tester.ensureVisible(find.text('Lanjut: Pilih Payer'));
        await tester.tap(find.text('Lanjut: Pilih Payer'));
        await tester.pumpAndSettle();

        // Step 2: Select Payer
        expect(find.text('Langkah 2 dari 4'), findsOneWidget);
        await tester.tap(find.text('Fahmi'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Lanjut: Lihat Perhitungan'));
        await tester.pumpAndSettle();

        // Step 3: Preview Calculation
        expect(find.text('Langkah 3 dari 4'), findsOneWidget);
        expect(find.text('Rp 33.334'), findsOneWidget);
        expect(find.text('Rp 33.333'), findsNWidgets(2));

        await tester.ensureVisible(find.text('Lanjut: Lihat Hasil'));
        await tester.tap(find.text('Lanjut: Lihat Hasil'));
        await tester.pumpAndSettle();

        // Step 4: Result & Save
        expect(find.text('Langkah 4 dari 4'), findsOneWidget);
        expect(find.text('Siapa Bayar Siapa?'), findsOneWidget);
        expect(find.text('Rp 66.666'), findsOneWidget);
        expect(find.text('+2 tagihan'), findsOneWidget);

        await tester.ensureVisible(find.text('Simpan & Buat Tagihan'));
        await tester.tap(find.text('Simpan & Buat Tagihan'));
        await tester.pumpAndSettle();

        verify(
          () => mockSplitRepo.createSplitBill(
            title: 'Makan Bareng',
            totalAmount: 100000,
            payerName: 'Fahmi',
            participantNames: ['Fahmi', 'Budi', 'Ani'],
            date: any(named: 'date'),
          ),
        ).called(1);

        // Navigated to DebtScreen showing the 2 generated RECEIVABLEs
        expect(find.text('Utang & Piutang'), findsOneWidget);
        expect(find.text('Budi'), findsOneWidget);
        expect(find.text('Ani'), findsOneWidget);
      },
    );
  });
}
