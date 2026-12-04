import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/app_constants.dart';

/// Factory for pre-configured [Dio] HTTP clients.
abstract final class DioClient {
  static Dio create({String? baseUrl}) {
    return Dio(
      BaseOptions(
        baseUrl: baseUrl ?? AppConstants.exchangeRateBaseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        headers: const {'Accept': 'application/json'},
      ),
    );
  }
}

/// Provides the shared [Dio] instance for external REST calls.
final dioProvider = Provider<Dio>((ref) {
  return DioClient.create();
});
