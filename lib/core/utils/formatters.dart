import 'package:intl/intl.dart';

/// Indonesian Rupiah and date formatters shared across Luma 2.
abstract final class LumaFormatters {
  static final NumberFormat _idrNumberFormat = NumberFormat.decimalPattern(
    'id_ID',
  );

  /// Formats a numeric amount into Indonesian Rupiah, e.g. `Rp 150.000`.
  ///
  /// When [isIncome] is `true`, prefixes `+`; when `false`, prefixes `-`.
  /// Zero amounts omit the sign prefix.
  static String formatIdr(num amount, {bool? isIncome}) {
    final rounded = amount.round();
    final absFormatted = 'Rp ${_idrNumberFormat.format(rounded.abs())}';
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

  /// Formats epoch milliseconds as `dd MMM` (e.g. `10 Sep`).
  static String formatDateShort(int epochMillis) {
    final date = DateTime.fromMillisecondsSinceEpoch(epochMillis);
    return DateFormat('dd MMM', 'id_ID').format(date);
  }

  /// Formats epoch milliseconds as `dd MMMM yyyy` (e.g. `04 Oktober 2026`).
  static String formatDateFull(int epochMillis) {
    final date = DateTime.fromMillisecondsSinceEpoch(epochMillis);
    return DateFormat('dd MMMM yyyy', 'id_ID').format(date);
  }

  /// Formats epoch milliseconds with relative prefix like `Hari Ini, 05 Oktober 2026` or `Kemarin, 04 Oktober 2026`.
  static String formatGroupDate(int epochMillis) {
    final date = DateTime.fromMillisecondsSinceEpoch(epochMillis);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);

    final diffDays = target.difference(today).inDays;
    final formattedDate = DateFormat('dd MMMM yyyy', 'id_ID').format(date);

    if (diffDays == 0) {
      return 'Hari Ini, $formattedDate';
    } else if (diffDays == -1) {
      return 'Kemarin, $formattedDate';
    } else {
      return formattedDate;
    }
  }

  /// Formats epoch milliseconds as time `HH:mm` (e.g. `17:30`).
  static String formatTime(int epochMillis) {
    final date = DateTime.fromMillisecondsSinceEpoch(epochMillis);
    return DateFormat('HH:mm', 'id_ID').format(date);
  }

  /// Formats epoch milliseconds as `dd MMMM yyyy, HH:mm` (e.g. `04 Oktober 2026, 20:33`).
  static String formatDateTimeFull(int epochMillis) {
    final date = DateTime.fromMillisecondsSinceEpoch(epochMillis);
    return DateFormat('dd MMMM yyyy, HH:mm', 'id_ID').format(date);
  }

  /// Formats a [DateTime] as `MMMM yyyy` (e.g. `Desember 2026`).
  static String formatMonthYear(DateTime date) {
    return DateFormat('MMMM yyyy', 'id_ID').format(date);
  }
}
