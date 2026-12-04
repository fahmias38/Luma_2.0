import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:luma_2/core/constants/app_constants.dart';
import 'package:luma_2/core/network/currency_rest_service.dart';
import 'package:mocktail/mocktail.dart';

class MockDio extends Mock implements Dio {}

void main() {
  late Directory tempDir;
  late Box<dynamic> settingsBox;
  late MockDio mockDio;
  late CurrencyRestService service;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('luma_currency_test_');
    Hive.init(tempDir.path);
    settingsBox = await Hive.openBox<dynamic>(AppConstants.settingsBox);
    mockDio = MockDio();
    service = CurrencyRestService(dio: mockDio, settingsBox: settingsBox);
  });

  tearDown(() async {
    await settingsBox.close();
    await Hive.deleteBoxFromDisk(AppConstants.settingsBox);
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('fetchIdrRates parses API response and caches it in Hive', () async {
    when(
      () => mockDio.get<Map<String, dynamic>>(
        '/latest',
        queryParameters: {'from': 'IDR', 'to': 'USD,SGD,EUR'},
      ),
    ).thenAnswer(
      (_) async => Response<Map<String, dynamic>>(
        requestOptions: RequestOptions(path: '/latest'),
        statusCode: 200,
        data: {
          'amount': 1.0,
          'base': 'IDR',
          'date': '2026-12-04',
          'rates': {'USD': 0.0000625, 'SGD': 0.000084, 'EUR': 0.000059},
        },
      ),
    );

    final result = await service.fetchIdrRates();

    expect(result.isFromCache, isFalse);
    expect(result.date, '2026-12-04');
    expect(result.rates['USD'], closeTo(0.0000625, 1e-9));
    expect(result.idrPerUnit('USD'), closeTo(16000.0, 0.01));
    expect(settingsBox.get(AppConstants.currencyRatesCacheKey), isNotNull);
  });

  test('fetchIdrRates falls back to Hive cache when offline', () async {
    await settingsBox.put(AppConstants.currencyRatesCacheKey, {
      'base': 'IDR',
      'date': '2026-12-03',
      'rates': {'USD': 0.000062, 'SGD': 0.000083, 'EUR': 0.000058},
    });
    await settingsBox.put(AppConstants.currencyRatesUpdatedAtKey, 1700000000000);

    when(
      () => mockDio.get<Map<String, dynamic>>(
        '/latest',
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/latest'),
        type: DioExceptionType.connectionError,
      ),
    );

    final result = await service.fetchIdrRates();

    expect(result.isFromCache, isTrue);
    expect(result.date, '2026-12-03');
    expect(result.rates['SGD'], closeTo(0.000083, 1e-9));
  });

  test('fetchIdrRates throws when offline and cache is empty', () async {
    when(
      () => mockDio.get<Map<String, dynamic>>(
        '/latest',
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/latest'),
        type: DioExceptionType.connectionTimeout,
      ),
    );

    await expectLater(service.fetchIdrRates(), throwsException);
  });
}
