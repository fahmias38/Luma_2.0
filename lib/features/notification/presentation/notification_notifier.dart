import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/notification_repository.dart';

class NotificationState {
  const NotificationState({
    this.notifications = const [],
    this.unreadCount = 0,
  });

  final List<NotificationItem> notifications;
  final int unreadCount;
}

class NotificationNotifier extends Notifier<NotificationState> {
  StreamSubscription<List<NotificationItem>>? _subscription;

  NotificationRepository get _repository => ref.read(notificationRepositoryProvider);

  @override
  NotificationState build() {
    _listenToNotifications();
    
    ref.onDispose(() {
      _subscription?.cancel();
    });

    return NotificationState(
      notifications: [],
      unreadCount: _repository.getUnreadCount(),
    );
  }

  void _listenToNotifications() {
    _subscription?.cancel();
    // Initial fetch
    _updateState();
    
    _subscription = _repository.watchNotifications().listen((_) {
      _updateState();
    });
  }

  void _updateState() {
    // Generate fresh notifications and count
    final items = _repository.generateNotifications();
    state = NotificationState(
      notifications: items,
      unreadCount: _repository.getUnreadCount(),
    );
  }

  Future<void> markAllAsRead() async {
    await _repository.markAllAsRead();
    _updateState(); // Refresh immediately after marking read
  }
}

final notificationNotifierProvider =
    NotifierProvider<NotificationNotifier, NotificationState>(NotificationNotifier.new);
