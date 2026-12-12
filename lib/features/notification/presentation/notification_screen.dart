import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import 'notification_notifier.dart';

class NotificationScreen extends ConsumerStatefulWidget {
  const NotificationScreen({super.key});

  @override
  ConsumerState<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends ConsumerState<NotificationScreen> {
  @override
  void deactivate() {
    // Mark as read when leaving the screen
    ref.read(notificationNotifierProvider.notifier).markAllAsRead();
    super.deactivate();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationNotifierProvider);
    final notifications = state.notifications;

    return Scaffold(
      backgroundColor: AppColors.canvasBackground,
      appBar: AppBar(
        title: const Text('Notifikasi'),
        backgroundColor: AppColors.cardBackground,
        foregroundColor: AppColors.textDark,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.done_all),
            tooltip: 'Tandai semua sudah dibaca',
            onPressed: () {
              ref.read(notificationNotifierProvider.notifier).markAllAsRead();
            },
          ),
        ],
      ),
      body: notifications.isEmpty
          ? const EmptyState(
              icon: Icons.notifications_off_outlined,
              title: 'Tidak Ada Notifikasi',
              description: 'Kamu sudah membaca semuanya.',
            )
          : ListView.builder(
              itemCount: notifications.length,
              itemBuilder: (context, index) {
                final item = notifications[index];
                
                Color iconBgColor;
                Color iconColor;
                IconData icon;

                switch (item.type) {
                  case 'warning':
                    iconBgColor = AppColors.tertiary.withValues(alpha: 0.1);
                    iconColor = AppColors.tertiary;
                    icon = Icons.warning_amber_rounded;
                    break;
                  case 'success':
                    iconBgColor = AppColors.secondary.withValues(alpha: 0.1);
                    iconColor = AppColors.secondary;
                    icon = Icons.check_circle_outline;
                    break;
                  case 'info':
                  default:
                    iconBgColor = AppColors.primary.withValues(alpha: 0.1);
                    iconColor = AppColors.primary;
                    icon = Icons.info_outline;
                    break;
                }

                return Container(
                  color: item.isUnread ? AppColors.primary.withValues(alpha: 0.05) : Colors.transparent,
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: iconBgColor,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, color: iconColor, size: 24),
                    ),
                    title: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            style: TextStyle(
                              fontWeight: item.isUnread ? FontWeight.bold : FontWeight.w600,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        Text(
                          item.timestampLabel,
                          style: TextStyle(
                            fontSize: 12,
                            color: item.isUnread ? AppColors.primary : AppColors.textMuted,
                            fontWeight: item.isUnread ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Text(
                        item.message,
                        style: TextStyle(
                          color: AppColors.textMuted,
                          height: 1.3,
                        ),
                      ),
                    ),
                    onTap: () {
                      // Navigate to Debt Detail
                      context.push('/debt/${item.id}');
                    },
                  ),
                );
              },
            ),
    );
  }
}
