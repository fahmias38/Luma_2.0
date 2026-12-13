import 'package:intl/intl.dart';

/// Formatting helpers tailored for the Transaction module UI.
abstract final class TransactionFormatters {
  static final NumberFormat _numberFormat = NumberFormat.decimalPattern('id_ID');

  /// Formats an integer Rupiah amount without space after `Rp`, e.g. `Rp20.000`.
  ///
  /// When [isIncome] is `true`, prefixes `+`; when `false`, prefixes `-`.
  static String formatCompactIdr(num amount, {bool? isIncome}) {
    final rounded = amount.round();
    final absFormatted = 'Rp${_numberFormat.format(rounded.abs())}';
    if (rounded == 0) {
      return absFormatted;
    }
    if (isIncome == true) {
      return '+$absFormatted';
    }
    if (isIncome == false) {
      return '-$absFormatted';
    }
    return rounded < 0 ? '-$absFormatted' : absFormatted;
  }

  /// Formats epoch milliseconds as `Hari Ini, dd MMMM yyyy`,
  /// `Kemarin, dd MMMM yyyy`, or `dd MMMM yyyy`.
  static String formatDateGroupHeader(int epochMillis, {DateTime? now}) {
    final date = DateTime.fromMillisecondsSinceEpoch(epochMillis);
    final reference = now ?? DateTime.now();
    final targetDay = DateTime(date.year, date.month, date.day);
    final today = DateTime(reference.year, reference.month, reference.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final formattedDate = DateFormat('dd MMMM yyyy', 'id_ID').format(date);

    if (targetDay == today) {
      return 'Hari Ini, $formattedDate';
    }
    if (targetDay == yesterday) {
      return 'Kemarin, $formattedDate';
    }
    return formattedDate;
  }

  /// Formats epoch milliseconds as `HH:mm` (e.g. `17:30`).
  static String formatTime(int epochMillis) {
    final date = DateTime.fromMillisecondsSinceEpoch(epochMillis);
    return DateFormat('HH:mm', 'id_ID').format(date);
  }

  /// Formats epoch milliseconds as `dd MMMM yyyy, HH:mm` (e.g. `04 Oktober 2026, 20:33`).
  static String formatDetailDateTime(int epochMillis) {
    final date = DateTime.fromMillisecondsSinceEpoch(epochMillis);
    return DateFormat('dd MMMM yyyy, HH:mm', 'id_ID').format(date);
  }

  /// Formats epoch milliseconds as `dd/MM/yyyy` (e.g. `05/10/2026`).
  static String formatPickerDate(int epochMillis) {
    final date = DateTime.fromMillisecondsSinceEpoch(epochMillis);
    return DateFormat('dd/MM/yyyy', 'id_ID').format(date);
  }
}
