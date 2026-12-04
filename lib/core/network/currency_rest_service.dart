import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../constants/app_constants.dart';
import '../storage/hive_initializer.dart';
import 'dio_client.dart';

/// Live or cached exchange rate snapshot from IDR to target currencies.
class ExchangeRateResult {
  const ExchangeRateResult({
    required this.baseCurrency,
    required this.rates,
    required this.date,
    required this.isFromCache,
    required this.updatedAtMillis,
  });

  final String baseCurrency;
  final Map<String, double> rates;
  final String date;
  final bool isFromCache;
  final int updatedAtMillis;

  /// Returns how many IDR equal 1 unit of [currencyCode] (e.g. 1 USD -> ~16.000 IDR).
  double? idrPerUnit(String currencyCode) {
    final rate = rates[currencyCode];
    if (rate == null || rate <= 0) return null;
    return 1.0 / rate;
  }
}

/// Fetches live IDR -> USD/SGD/EUR exchange rates with Hive cache fallback when offline.
class CurrencyRestService {
  CurrencyRestService({required Dio dio, required Box<dynamic> settingsBox})
    : _dio = dio,
      _settingsBox = settingsBox;

  final Dio _dio;
  final Box<dynamic> _settingsBox;

  static const List<String> targetCurrencies = ['USD', 'SGD', 'EUR'];

  /// Fetches live rates from Frankfurter REST API and caches them in Hive.
  ///
  /// Falls back to cached Hive values if the network request fails.
  Future<ExchangeRateResult> fetchIdrRates() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/latest',
        queryParameters: {'from': 'IDR', 'to': targetCurrencies.join(',')},
      );

      final data = response.data;
      if (data == null || data['rates'] is! Map) {
        throw const FormatException('Invalid exchange rate response.');
      }

      final rawRates = data['rates'] as Map<dynamic, dynamic>;
      final parsedRates = <String, double>{};
      for (final code in targetCurrencies) {
        final value = rawRates[code];
        if (value is num) {
          parsedRates[code] = value.toDouble();
        }
      }

      if (parsedRates.isEmpty) {
        throw const FormatException('No target rates found in response.');
      }

      final date = (data['date'] as String?) ?? '';
      final nowMillis = DateTime.now().millisecondsSinceEpoch;

      await _settingsBox.put(AppConstants.currencyRatesCacheKey, {
        'base': 'IDR',
        'date': date,
        'rates': parsedRates,
      });
      await _settingsBox.put(AppConstants.currencyRatesUpdatedAtKey, nowMillis);

      return ExchangeRateResult(
        baseCurrency: 'IDR',
        rates: parsedRates,
        date: date,
        isFromCache: false,
        updatedAtMillis: nowMillis,
      );
    } catch (_) {
      final cached = _readCachedRates();
      if (cached != null) {
        return cached;
      }
      throw Exception(
        'Gagal memuat kurs mata uang. Periksa koneksi internet Anda.',
      );
    }
  }

  /// Reads the last cached exchange rates from Hive without calling the network.
  ExchangeRateResult? getCachedRates() => _readCachedRates();

  ExchangeRateResult? _readCachedRates() {
    final cachedRaw = _settingsBox.get(AppConstants.currencyRatesCacheKey);
    if (cachedRaw is! Map) return null;

    final rawRates = cachedRaw['rates'];
    if (rawRates is! Map) return null;

    final parsedRates = <String, double>{};
    for (final entry in rawRates.entries) {
      final key = entry.key.toString();
      final val = entry.value;
      if (val is num) {
        parsedRates[key] = val.toDouble();
      }
    }

    if (parsedRates.isEmpty) return null;

    final updatedAt =
        _settingsBox.get(AppConstants.currencyRatesUpdatedAtKey) as int? ?? 0;

    return ExchangeRateResult(
      baseCurrency: (cachedRaw['base'] as String?) ?? 'IDR',
      rates: parsedRates,
      date: (cachedRaw['date'] as String?) ?? '',
      isFromCache: true,
      updatedAtMillis: updatedAt,
    );
  }
}

/// Provides [CurrencyRestService] wired with Dio and Hive `settings` box.
final currencyRestServiceProvider = Provider<CurrencyRestService>((ref) {
  return CurrencyRestService(
    dio: ref.watch(dioProvider),
    settingsBox: ref.watch(settingsBoxProvider),
  );
});

/// AsyncProvider that loads and refreshes the IDR exchange rate card.
final exchangeRatesProvider = FutureProvider<ExchangeRateResult>((ref) async {
  final service = ref.watch(currencyRestServiceProvider);
  return service.fetchIdrRates();
});
