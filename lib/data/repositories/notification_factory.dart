import '../../core/models/app_notification.dart';
import '../../core/models/persisted_state.dart';

AppNotification? maybeNotification({
  required PersistedState state,
  required DateTime now,
  required AppNotificationType type,
  required String title,
  required String body,
  required String route,
}) {
  if (!state.notificationsEnabled) return null;
  return AppNotification(
    id: 'ntf-${type.name}-${state.notifications.length}-${now.microsecondsSinceEpoch}',
    type: type,
    title: title,
    body: body,
    createdAt: now,
    read: false,
    route: route,
  );
}

List<AppNotification> prependNotification(
  PersistedState state,
  AppNotification? notification,
) {
  if (notification == null) return state.notifications;
  return [notification, ...state.notifications];
}
