import 'dart:convert';

import 'app_notification.dart';
import 'demo_configuration.dart';
import 'finance_models.dart';
import 'verification_models.dart';
import 'wallet_models.dart';

const int kStateSchemaVersion = 1;

enum NovaThemePreference { system, light, dark }

class PersistedState {
  const PersistedState({
    required this.schemaVersion,
    required this.onboardingComplete,
    required this.customer,
    required this.account,
    required this.card,
    required this.transactions,
    required this.wallet,
    required this.verification,
    required this.notifications,
    required this.demo,
    required this.themePreference,
    required this.balanceHidden,
    required this.notificationsEnabled,
  });

  final int schemaVersion;
  final bool onboardingComplete;
  final CustomerProfile customer;
  final BankAccount account;
  final VirtualCard card;
  final List<BankTransaction> transactions;
  final WalletProvisioningRecord? wallet;
  final VerificationSession verification;
  final List<AppNotification> notifications;
  final DemoConfiguration demo;
  final NovaThemePreference themePreference;
  final bool balanceHidden;
  final bool notificationsEnabled;

  List<BankTransaction> get visibleTransactions =>
      demo.hideTransactions ? const [] : transactions;

  int get unreadCount => notificationsEnabled
      ? notifications.where((item) => !item.read).length
      : 0;

  PersistedState copyWith({
    int? schemaVersion,
    bool? onboardingComplete,
    CustomerProfile? customer,
    BankAccount? account,
    VirtualCard? card,
    List<BankTransaction>? transactions,
    WalletProvisioningRecord? wallet,
    bool clearWallet = false,
    VerificationSession? verification,
    List<AppNotification>? notifications,
    DemoConfiguration? demo,
    NovaThemePreference? themePreference,
    bool? balanceHidden,
    bool? notificationsEnabled,
  }) {
    return PersistedState(
      schemaVersion: schemaVersion ?? this.schemaVersion,
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      customer: customer ?? this.customer,
      account: account ?? this.account,
      card: card ?? this.card,
      transactions: transactions ?? this.transactions,
      wallet: clearWallet ? null : (wallet ?? this.wallet),
      verification: verification ?? this.verification,
      notifications: notifications ?? this.notifications,
      demo: demo ?? this.demo,
      themePreference: themePreference ?? this.themePreference,
      balanceHidden: balanceHidden ?? this.balanceHidden,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
    );
  }

  String encode() => jsonEncode(toJson());

  Map<String, Object?> toJson() => {
    'schemaVersion': schemaVersion,
    'onboardingComplete': onboardingComplete,
    'customer': customer.toJson(),
    'account': account.toJson(),
    'card': card.toJson(),
    'transactions': transactions.map((item) => item.toJson()).toList(),
    'wallet': wallet?.toJson(),
    'verification': verification.toJson(),
    'notifications': notifications.map((item) => item.toJson()).toList(),
    'demo': demo.toJson(),
    'themePreference': themePreference.name,
    'balanceHidden': balanceHidden,
    'notificationsEnabled': notificationsEnabled,
  };

  static PersistedState decode(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const FormatException('Demonstration data is not an object.');
    }
    return PersistedState.fromJson(Map<String, Object?>.from(decoded));
  }

  factory PersistedState.fromJson(Map<String, Object?> json) {
    final version = (json['schemaVersion'] as num?)?.toInt();
    if (version != kStateSchemaVersion) {
      throw FormatException('Unsupported demonstration schema: $version');
    }
    final walletJson = json['wallet'];
    return PersistedState(
      schemaVersion: version!,
      onboardingComplete: json['onboardingComplete']! as bool,
      customer: CustomerProfile.fromJson(
        Map<String, Object?>.from(json['customer']! as Map),
      ),
      account: BankAccount.fromJson(
        Map<String, Object?>.from(json['account']! as Map),
      ),
      card: VirtualCard.fromJson(
        Map<String, Object?>.from(json['card']! as Map),
      ),
      transactions: [
        for (final item in json['transactions']! as List)
          BankTransaction.fromJson(Map<String, Object?>.from(item as Map)),
      ],
      wallet: walletJson == null
          ? null
          : WalletProvisioningRecord.fromJson(
              Map<String, Object?>.from(walletJson as Map),
            ),
      verification: _normalizeInterrupted(
        VerificationSession.fromJson(
          Map<String, Object?>.from(json['verification']! as Map),
        ),
      ),
      notifications: [
        for (final item in json['notifications']! as List)
          AppNotification.fromJson(Map<String, Object?>.from(item as Map)),
      ],
      demo: DemoConfiguration.fromJson(
        Map<String, Object?>.from(json['demo']! as Map),
      ),
      themePreference: NovaThemePreference.values.byName(
        json['themePreference']! as String,
      ),
      balanceHidden: json['balanceHidden']! as bool,
      notificationsEnabled: json['notificationsEnabled']! as bool,
    );
  }
}

VerificationSession _normalizeInterrupted(VerificationSession session) {
  if (session.status == VerificationStatus.livenessInProgress ||
      session.status == VerificationStatus.processing) {
    return session.copyWith(status: VerificationStatus.livenessPreparation);
  }
  return session;
}
