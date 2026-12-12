import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luma_2/app.dart';
import 'package:luma_2/core/network/currency_rest_service.dart';
import 'package:luma_2/core/storage/hive_initializer.dart';
import 'package:luma_2/features/auth/data/auth_repository.dart';
import 'package:luma_2/features/auth/domain/user_model.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await initializeDateFormatting('id_ID', null);
    final tempDir = await Directory.systemTemp.createTemp();
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall methodCall) async {
      if (methodCall.method == 'getApplicationDocumentsDirectory') {
        return tempDir.path;
      }
      return null;
    });
    await HiveInitializer.init();
  });

  testWidgets('Unauthenticated startup navigates from Splash to Login', (
    tester,
  ) async {
    final mockAuth = _MockAuthRepository();
    when(() => mockAuth.checkSession()).thenAnswer((_) async => false);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(mockAuth)],
        child: const LumaApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Masuk ke Akun Anda'), findsOneWidget);
    expect(find.text('Daftar Sekarang'), findsOneWidget);
  });

  testWidgets('Authenticated startup opens 4-tab MainShell and Profile tab', (
    tester,
  ) async {
    final mockAuth = _MockAuthRepository();
    const user = UserModel(
      id: 'user-1',
      email: 'fahri@luma.app',
      fullName: 'Fahri',
    );
    when(() => mockAuth.checkSession()).thenAnswer((_) async => true);
    when(() => mockAuth.getCurrentUser()).thenReturn(user);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(mockAuth),
          exchangeRatesProvider.overrideWith(
            (ref) async => const ExchangeRateResult(
              baseCurrency: 'IDR',
              rates: {'USD': 0.0000625, 'SGD': 0.000084, 'EUR': 0.000059},
              date: '2026-12-04',
              isFromCache: false,
              updatedAtMillis: 1700000000000,
            ),
          ),
        ],
        child: const LumaApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Beranda'), findsWidgets);
    expect(find.text('Transaksi'), findsOneWidget);
    expect(find.text('Utang'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();

    expect(find.text('Profil & Pengaturan'), findsOneWidget);
    expect(find.text('Fahri'), findsOneWidget);
    expect(find.text('1 USD'), findsOneWidget);
  });
}
