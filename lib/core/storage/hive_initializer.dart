import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../features/debt/data/debt_receivable_model.dart';
import '../../features/debt/data/payment_model.dart';
import '../../features/split_bill/data/split_bill_model.dart';
import '../../features/split_bill/data/split_bill_participant_model.dart';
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
      if (!Hive.isAdapterRegistered(2)) {
        Hive.registerAdapter(DebtReceivableModelAdapter());
      }
      if (!Hive.isAdapterRegistered(3)) {
        Hive.registerAdapter(PaymentModelAdapter());
      }
      if (!Hive.isAdapterRegistered(4)) {
        Hive.registerAdapter(SplitBillModelAdapter());
      }
      if (!Hive.isAdapterRegistered(5)) {
        Hive.registerAdapter(SplitBillParticipantModelAdapter());
      }
      _initialized = true;
    }

    if (!Hive.isBoxOpen(AppConstants.settingsBox)) {
      await Hive.openBox<dynamic>(AppConstants.settingsBox);
    }
    if (!Hive.isBoxOpen(AppConstants.transactionsBox)) {
      await Hive.openBox<TransactionModel>(AppConstants.transactionsBox);
    }
    if (!Hive.isBoxOpen(AppConstants.debtReceivablesBox)) {
      await Hive.openBox<DebtReceivableModel>(AppConstants.debtReceivablesBox);
    }
    if (!Hive.isBoxOpen(AppConstants.paymentsBox)) {
      await Hive.openBox<PaymentModel>(AppConstants.paymentsBox);
    }
    if (!Hive.isBoxOpen(AppConstants.splitBillsBox)) {
      await Hive.openBox<SplitBillModel>(AppConstants.splitBillsBox);
    }
    if (!Hive.isBoxOpen(AppConstants.splitBillParticipantsBox)) {
      await Hive.openBox<SplitBillParticipantModel>(
        AppConstants.splitBillParticipantsBox,
      );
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
