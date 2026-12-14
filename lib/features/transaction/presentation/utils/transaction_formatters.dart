import 'package:intl/intl.dart';

abstract final class TransactionFormatters {
  static final NumberFormat _numberFormat = NumberFormat.decimalPattern('id_ID');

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

  static String formatTime(int epochMillis) {
    final date = DateTime.fromMillisecondsSinceEpoch(epochMillis);
    return DateFormat('HH:mm', 'id_ID').format(date);
  }

  static String formatDetailDateTime(int epochMillis) {
    final date = DateTime.fromMillisecondsSinceEpoch(epochMillis);
    return DateFormat('dd MMMM yyyy, HH:mm', 'id_ID').format(date);
  }

  static String formatPickerDate(int epochMillis) {
    final date = DateTime.fromMillisecondsSinceEpoch(epochMillis);
    return DateFormat('dd/MM/yyyy', 'id_ID').format(date);
  }
}
