import 'package:intl/intl.dart';

abstract final class LumaFormatters {
  static final NumberFormat _idrNumberFormat = NumberFormat.decimalPattern(
    'id_ID',
  );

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

  static String formatDateShort(int epochMillis) {
    final date = DateTime.fromMillisecondsSinceEpoch(epochMillis);
    return DateFormat('dd MMM', 'id_ID').format(date);
  }

  static String formatDateFull(int epochMillis) {
    final date = DateTime.fromMillisecondsSinceEpoch(epochMillis);
    return DateFormat('dd MMMM yyyy', 'id_ID').format(date);
  }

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

  static String formatTime(int epochMillis) {
    final date = DateTime.fromMillisecondsSinceEpoch(epochMillis);
    return DateFormat('HH:mm', 'id_ID').format(date);
  }

  static String formatDateTimeFull(int epochMillis) {
    final date = DateTime.fromMillisecondsSinceEpoch(epochMillis);
    return DateFormat('dd MMMM yyyy, HH:mm', 'id_ID').format(date);
  }

  static String formatMonthYear(DateTime date) {
    return DateFormat('MMMM yyyy', 'id_ID').format(date);
  }
}
