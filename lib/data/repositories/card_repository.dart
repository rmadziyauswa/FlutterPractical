import '../../app/app_config.dart';
import '../../core/errors/app_exception.dart';
import '../../core/models/app_notification.dart';
import '../../core/models/finance_models.dart';
import '../../core/utilities/money.dart';
import 'app_state_store.dart';
import 'notification_factory.dart';

abstract class CardRepository {
  Future<void> setFrozen(bool frozen);

  Future<void> setDailyLimit(int minorUnits);
}

class CardRepositoryImpl implements CardRepository {
  CardRepositoryImpl(this._store, this._clock);

  final AppStateStore _store;
  final DateTime Function() _clock;

  @override
  Future<void> setFrozen(bool frozen) async {
    final current = _store.current;
    final nextStatus = frozen ? CardStatus.frozen : CardStatus.active;
    if (current.card.status == nextStatus) return;
    final now = _clock();
    final wallet = current.wallet?.copyWith(suspended: frozen);
    final notification = maybeNotification(
      state: current,
      now: now,
      type: frozen
          ? AppNotificationType.cardFrozen
          : AppNotificationType.cardUnfrozen,
      title: frozen ? 'Card frozen' : 'Card unfrozen',
      body: frozen
          ? 'Your ${AppConfig.name} virtual debit card is frozen for this demonstration. Simulated wallet provisioning is paused.'
          : 'Your ${AppConfig.name} virtual debit card is active again in this demonstration.',
      route: '/cards',
    );
    await _store.commit(
      current.copyWith(
        card: current.card.copyWith(status: nextStatus),
        wallet: wallet,
        notifications: prependNotification(current, notification),
      ),
    );
  }

  @override
  Future<void> setDailyLimit(int minorUnits) async {
    final current = _store.current;
    if (minorUnits < CardLimitBounds.minMinor ||
        minorUnits > CardLimitBounds.maxMinor) {
      throw const AppException(
        'Choose a daily limit between \$50 and \$5,000.',
      );
    }
    final next = CardLimitBounds.clamp(minorUnits);
    if (next == current.card.dailyLimitMinor) return;
    final now = _clock();
    final notification = maybeNotification(
      state: current,
      now: now,
      type: AppNotificationType.spendingLimitChanged,
      title: 'Spending limit updated',
      body:
          'The fictional daily limit is now ${formatMoney(next)}. This does not affect a real card.',
      route: '/cards',
    );
    await _store.commit(
      current.copyWith(
        card: current.card.copyWith(dailyLimitMinor: next),
        notifications: prependNotification(current, notification),
      ),
    );
  }
}
