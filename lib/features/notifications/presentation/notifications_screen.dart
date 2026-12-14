import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_controller.dart';
import '../../../app/providers.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/notification_tile.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final items = state.notifications;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (items.any((item) => !item.read))
            TextButton(
              onPressed: () =>
                  ref.read(notificationRepositoryProvider).markAllRead(),
              child: const Text('Mark all read'),
            ),
        ],
      ),
      body: items.isEmpty
          ? const EmptyState(
              title: 'No notifications',
              message: 'Demonstration notices will appear here.',
              icon: Icons.notifications_none,
            )
          : ListView(
              padding: const EdgeInsets.only(bottom: AppSpacing.xl),
              children: [
                for (final item in items)
                  NotificationTile(
                    notification: item,
                    onTap: () async {
                      await ref
                          .read(notificationRepositoryProvider)
                          .markRead(item.id);
                      if (!context.mounted) return;
                      const shellRoutes = {
                        '/dashboard',
                        '/cards',
                        '/activity',
                        '/profile',
                      };
                      if (shellRoutes.contains(item.route)) {
                        context.go(item.route);
                      } else {
                        context.push(item.route);
                      }
                    },
                  ),
              ],
            ),
    );
  }
}
