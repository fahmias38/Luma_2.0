import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../features/transaction/data/transaction_model.dart';
import '../constants/app_constants.dart';

/// Initializes Hive local storage and opens core boxes required at startup.
abstract final class HiveInitializer {
  static bool _initialized = false;

  /// Initializes Hive for Flutter, registers adapters, and ensures core boxes are open.
  static Future<void> init() async {
    if (!_initialized) {
      await Hive.initFlutter();
      if (!Hive.isAdapterRegistered(1)) {
        Hive.registerAdapter(TransactionModelAdapter());
      }
      _initialized = true;
    }

    if (!Hive.isBoxOpen(AppConstants.settingsBox)) {
      await Hive.openBox<dynamic>(AppConstants.settingsBox);
    }
    if (!Hive.isBoxOpen(AppConstants.transactionsBox)) {
      await Hive.openBox<TransactionModel>(AppConstants.transactionsBox);
    }
  }

  /// Returns the opened `settings` box.
  static Box<dynamic> get settingsBox =>
      Hive.box<dynamic>(AppConstants.settingsBox);
}

/// Provides the Hive `settings` box to Riverpod consumers.
final settingsBoxProvider = Provider<Box<dynamic>>((ref) {
  return HiveInitializer.settingsBox;
});
