import '../../core/models/app_notification.dart';
import '../../core/models/persisted_state.dart';
import '../fixtures/seed_data.dart';
import 'app_state_store.dart';

abstract class NotificationRepository {
  Future<void> markRead(String id);

  Future<void> markAllRead();

  Future<void> setEnabled(bool enabled);

  Future<void> seedSamples(DateTime now);
}

class NotificationRepositoryImpl implements NotificationRepository {
  NotificationRepositoryImpl(this._store);

  final AppStateStore _store;

  @override
  Future<void> markRead(String id) async {
    final current = _store.current;
    final next = [
      for (final item in current.notifications)
        if (item.id == id) item.copyWith(read: true) else item,
    ];
    await _store.commit(current.copyWith(notifications: next));
  }

  @override
  Future<void> markAllRead() async {
    final current = _store.current;
    await _store.commit(
      current.copyWith(
        notifications: [
          for (final item in current.notifications) item.copyWith(read: true),
        ],
      ),
    );
  }

  @override
  Future<void> setEnabled(bool enabled) async {
    await _store.commit(_store.current.copyWith(notificationsEnabled: enabled));
  }

  @override
  Future<void> seedSamples(DateTime now) async {
    final current = _store.current;
    final samples = _samples(now);
    final existing = current.notifications.map((item) => item.type).toSet();
    final missing = [
      for (final sample in samples)
        if (!existing.contains(sample.type)) sample,
    ];
    if (missing.isEmpty) return;
    await _store.commit(
      current.copyWith(notifications: [...missing, ...current.notifications]),
    );
  }

  List<AppNotification> _samples(DateTime now) {
    AppNotification make(
      AppNotificationType type,
      String title,
      String body,
      String route,
      int minutesAgo,
    ) {
      return AppNotification(
        id: 'ntf-seed-${type.name}',
        type: type,
        title: title,
        body: body,
        createdAt: now.subtract(Duration(minutes: minutesAgo)),
        read: false,
        route: route,
      );
    }

    return [
      make(
        AppNotificationType.verificationStarted,
        'Identity verification started',
        'Sample notification. The identity check in this app is simulated.',
        '/verify',
        50,
      ),
      make(
        AppNotificationType.verificationCompleted,
        'Identity verified (Demo)',
        'Sample notification for a completed demonstration check.',
        '/verify',
        40,
      ),
      make(
        AppNotificationType.verificationAttention,
        'Verification needs attention',
        'Sample notification for an unsuccessful demonstration check.',
        '/verify',
        35,
      ),
      make(
        AppNotificationType.verificationPending,
        'Verification pending',
        'Sample notification for the simulated review queue.',
        '/verify',
        30,
      ),
      make(
        AppNotificationType.cardFrozen,
        'Card frozen',
        'Sample notification. The virtual card can be frozen in this demo.',
        '/cards',
        25,
      ),
      make(
        AppNotificationType.cardUnfrozen,
        'Card unfrozen',
        'Sample notification. Unfreezing restores the previous demo state.',
        '/cards',
        20,
      ),
      make(
        AppNotificationType.walletAdded,
        'Demo card added',
        'Sample notification. The card was added only inside this app.',
        '/cards',
        15,
      ),
      make(
        AppNotificationType.walletRemoved,
        'Demo card removed',
        'Sample notification for removing a simulated wallet card.',
        '/cards',
        10,
      ),
      make(
        AppNotificationType.spendingLimitChanged,
        'Spending limit updated',
        'Sample notification for the fictional daily limit.',
        '/cards',
        5,
      ),
    ];
  }
}

PersistedState seededState({DateTime? now, bool onboardingComplete = false}) {
  return buildSeed(now: now, onboardingComplete: onboardingComplete);
}
