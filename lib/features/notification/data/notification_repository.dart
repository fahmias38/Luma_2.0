import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_constants.dart';
import '../../debt/data/debt_receivable_model.dart';

/// Data class for derived notifications.
class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.type, // 'warning' (DEBT), 'info' (RECEIVABLE), 'success' (PAID)
    required this.date,
    required this.timestampLabel,
    required this.isUnread,
  });

  final String id;
  final String title;
  final String message;
  final String type;
  final int date;
  final String timestampLabel;
  final bool isUnread;
}

/// Repository contract for Notification stream and read-state management.
abstract class NotificationRepository {
  /// Stream of derived notifications based on Debt & Receivable states.
  Stream<List<NotificationItem>> watchNotifications();
  
  /// Get current unread notification count.
  int getUnreadCount();

  /// Mark all current notifications as read.
  Future<void> markAllAsRead();

  List<NotificationItem> generateNotifications();
}

class NotificationRepositoryImpl implements NotificationRepository {
  Box<DebtReceivableModel> get _debtBox =>
      Hive.box<DebtReceivableModel>(AppConstants.debtReceivablesBox);
  
  Box get _settingsBox => Hive.box(AppConstants.settingsBox);

  int get _lastViewedAt =>
      _settingsBox.get(AppConstants.lastViewedNotificationAtKey, defaultValue: 0) as int;

  @override
  Stream<List<NotificationItem>> watchNotifications() {
    return _debtBox.watch().map((_) => generateNotifications()).distinct();
  }

  @override
  int getUnreadCount() {
    return generateNotifications().where((n) => n.isUnread).length;
  }

  @override
  Future<void> markAllAsRead() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _settingsBox.put(AppConstants.lastViewedNotificationAtKey, now);
  }

  @override
  List<NotificationItem> generateNotifications() {
    final debts = _debtBox.values.toList();
    final notifications = <NotificationItem>[];
    final lastViewed = _lastViewedAt;

    for (final debt in debts) {
      final isSplitBill = debt.source == 'SPLIT_BILL';
      final titlePrefix = isSplitBill ? 'Split Bill: ' : '';
      
      String type;
      String message;
      // Date used for ordering: use updatedAt if available, else date
      final sortDate = debt.updatedAt > 0 ? debt.updatedAt : debt.date;
      final isUnread = sortDate > lastViewed;

      if (debt.status == 'PAID') {
        type = 'success';
        message = debt.type == 'DEBT' 
            ? 'Utang Anda kepada ${debt.personName} telah Lunas.'
            : 'Piutang dari ${debt.personName} telah Lunas.';
      } else if (debt.type == 'DEBT') {
        type = 'warning';
        message = 'Utang belum lunas kepada ${debt.personName}. Sisa kewajiban: ${_formatAmount(debt.amount - debt.paidAmount)}';
      } else {
        type = 'info';
        message = 'Piutang belum lunas dari ${debt.personName}. Sisa: ${_formatAmount(debt.amount - debt.paidAmount)}';
      }

      notifications.add(
        NotificationItem(
          id: debt.id,
          title: '$titlePrefix${debt.personName}',
          message: message,
          type: type,
          date: sortDate,
          timestampLabel: _getRelativeTimestamp(sortDate),
          isUnread: isUnread,
        ),
      );
    }

    // Sort descending by date
    notifications.sort((a, b) => b.date.compareTo(a.date));
    return notifications;
  }

  String _formatAmount(int amount) {
    return NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(amount);
  }

  String _getRelativeTimestamp(int epochMillis) {
    final date = DateTime.fromMillisecondsSinceEpoch(epochMillis);
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inMinutes < 1) {
      return 'Baru saja';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes} mnt';
    } else if (diff.inHours < 24 && now.day == date.day) {
      return '${diff.inHours} jam';
    } else if (diff.inDays == 1 || (diff.inHours < 48 && now.day != date.day)) {
      return 'Kemarin';
    } else {
      return DateFormat('dd MMM').format(date);
    }
  }
}

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepositoryImpl();
});
