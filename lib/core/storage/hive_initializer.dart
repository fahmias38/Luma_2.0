import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../constants/app_constants.dart';

/// Initializes Hive local storage and opens core boxes required at startup.
abstract final class HiveInitializer {
  static bool _initialized = false;

  /// Initializes Hive for Flutter and ensures the `settings` box is open.
  static Future<void> init() async {
    if (!_initialized) {
      await Hive.initFlutter();
      _initialized = true;
    }

    if (!Hive.isBoxOpen(AppConstants.settingsBox)) {
      await Hive.openBox<dynamic>(AppConstants.settingsBox);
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
