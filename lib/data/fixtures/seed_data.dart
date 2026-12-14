import '../../core/models/app_notification.dart';
import '../../core/models/demo_configuration.dart';
import '../../core/models/finance_models.dart';
import '../../core/models/persisted_state.dart';
import '../../core/models/verification_models.dart';
import '../../domain/ledger.dart';

const _paymentMethod = 'Virtual debit •••• 4829';

PersistedState buildSeed({DateTime? now, bool onboardingComplete = false}) {
  final clock = now ?? DateTime.now();
  final transactions = <BankTransaction>[];
  var sequence = 1;

  BankTransaction add({
    required String merchant,
    required SpendingCategory category,
    required int amountMinor,
    required TransactionDirection direction,
    required TransactionStatus status,
    required DateTime at,
  }) {
    final id = 'tx-${sequence.toString().padLeft(3, '0')}';
    sequence += 1;
    final transaction = BankTransaction(
      id: id,
      merchant: merchant,
      category: category,
      amountMinor: amountMinor,
      direction: direction,
      status: status,
      occurredAt: at,
      currencyCode: 'USD',
      paymentMethod: _paymentMethod,
      reference: 'KUMUSHA-TX-DEMO-${id.toUpperCase()}',
    );
    transactions.add(transaction);
    return transaction;
  }

  DateTime thisMonth(int day, int hour, int minute) {
    final clamped = day < 1 ? 1 : (day > clock.day ? clock.day : day);
    return DateTime(clock.year, clock.month, clamped, hour, minute);
  }

  DateTime daysAgo(int days, int hour) {
    final day = DateTime(clock.year, clock.month, clock.day, hour);
    return day.subtract(Duration(days: days));
  }

  add(
    merchant: 'Northwind Payroll',
    category: SpendingCategory.income,
    amountMinor: AccountSummary.targetIncomeMinor,
    direction: TransactionDirection.incoming,
    status: TransactionStatus.completed,
    at: thisMonth(1, 8, 5),
  );
  add(
    merchant: 'Northline Studio',
    category: SpendingCategory.shopping,
    amountMinor: 98000,
    direction: TransactionDirection.outgoing,
    status: TransactionStatus.completed,
    at: thisMonth(2, 14, 12),
  );
  add(
    merchant: 'Greenbasket',
    category: SpendingCategory.groceries,
    amountMinor: 64250,
    direction: TransactionDirection.outgoing,
    status: TransactionStatus.completed,
    at: thisMonth(4, 11, 20),
  );
  add(
    merchant: 'Cedar Bistro',
    category: SpendingCategory.dining,
    amountMinor: 45300,
    direction: TransactionDirection.outgoing,
    status: TransactionStatus.completed,
    at: thisMonth(6, 19, 40),
  );
  add(
    merchant: 'City Metro',
    category: SpendingCategory.transport,
    amountMinor: 22100,
    direction: TransactionDirection.outgoing,
    status: TransactionStatus.completed,
    at: thisMonth(8, 8, 15),
  );
  add(
    merchant: 'Lumina Cinema',
    category: SpendingCategory.entertainment,
    amountMinor: 38925,
    direction: TransactionDirection.outgoing,
    status: TransactionStatus.completed,
    at: thisMonth(10, 20, 5),
  );
  add(
    merchant: 'City Power',
    category: SpendingCategory.utilities,
    amountMinor: 15500,
    direction: TransactionDirection.outgoing,
    status: TransactionStatus.completed,
    at: thisMonth(12, 9, 0),
  );
  add(
    merchant: 'Noon Coffee',
    category: SpendingCategory.dining,
    amountMinor: 4200,
    direction: TransactionDirection.outgoing,
    status: TransactionStatus.pending,
    at: thisMonth(clock.day, 21, 10),
  );
  add(
    merchant: 'Harbor & Co',
    category: SpendingCategory.shopping,
    amountMinor: 12000,
    direction: TransactionDirection.outgoing,
    status: TransactionStatus.declined,
    at: thisMonth(clock.day, 16, 5),
  );

  const older = <(String, SpendingCategory, int)>[
    ('Fieldnote', SpendingCategory.shopping, 6400),
    ('Market Row', SpendingCategory.groceries, 5120),
    ('Pasta Lane', SpendingCategory.dining, 2860),
    ('North Cab', SpendingCategory.transport, 1840),
    ('Soundroom', SpendingCategory.entertainment, 4600),
    ('Netwave', SpendingCategory.utilities, 8900),
    ('Lumen Market', SpendingCategory.shopping, 7300),
    ('Daily Grocer', SpendingCategory.groceries, 3940),
    ('Cedar Bistro', SpendingCategory.dining, 2480),
    ('Ridewell', SpendingCategory.transport, 1560),
    ('Arcade Hall', SpendingCategory.entertainment, 3200),
    ('Harbor Water', SpendingCategory.utilities, 4100),
    ('Northline Studio', SpendingCategory.shopping, 12800),
    ('Greenbasket', SpendingCategory.groceries, 2760),
    ('Noon Coffee', SpendingCategory.dining, 890),
    ('City Metro', SpendingCategory.transport, 640),
    ('Lumina Cinema', SpendingCategory.entertainment, 2100),
    ('City Power', SpendingCategory.utilities, 9800),
    ('Harbor & Co', SpendingCategory.shopping, 5400),
    ('Market Row', SpendingCategory.groceries, 3330),
    ('Pasta Lane', SpendingCategory.dining, 4170),
    ('North Cab', SpendingCategory.transport, 2290),
    ('Soundroom', SpendingCategory.entertainment, 1750),
    ('Fieldnote', SpendingCategory.shopping, 2600),
    ('Daily Grocer', SpendingCategory.groceries, 6080),
    ('Ridewell', SpendingCategory.transport, 970),
  ];

  for (var index = 0; index < older.length; index++) {
    final item = older[index];
    add(
      merchant: item.$1,
      category: item.$2,
      amountMinor: item.$3,
      direction: TransactionDirection.outgoing,
      status: TransactionStatus.completed,
      at: daysAgo(32 + index * 2, 9 + (index % 8)),
    );
  }

  add(
    merchant: 'Northwind Payroll',
    category: SpendingCategory.income,
    amountMinor: 625000,
    direction: TransactionDirection.incoming,
    status: TransactionStatus.completed,
    at: daysAgo(40, 8),
  );
  add(
    merchant: 'Client Transfer',
    category: SpendingCategory.income,
    amountMinor: 85000,
    direction: TransactionDirection.incoming,
    status: TransactionStatus.completed,
    at: daysAgo(55, 11),
  );
  add(
    merchant: 'Lumen Market',
    category: SpendingCategory.refunds,
    amountMinor: 2400,
    direction: TransactionDirection.incoming,
    status: TransactionStatus.completed,
    at: daysAgo(36, 15),
  );
  add(
    merchant: 'Fieldnote',
    category: SpendingCategory.refunds,
    amountMinor: 1800,
    direction: TransactionDirection.incoming,
    status: TransactionStatus.completed,
    at: daysAgo(70, 13),
  );
  add(
    merchant: 'Arcade Hall',
    category: SpendingCategory.entertainment,
    amountMinor: 4500,
    direction: TransactionDirection.outgoing,
    status: TransactionStatus.declined,
    at: daysAgo(34, 19),
  );
  add(
    merchant: 'Market Row',
    category: SpendingCategory.groceries,
    amountMinor: 2200,
    direction: TransactionDirection.outgoing,
    status: TransactionStatus.pending,
    at: daysAgo(33, 18),
  );

  transactions.sort((a, b) => b.occurredAt.compareTo(a.occurredAt));

  var effects = 0;
  for (final transaction in transactions) {
    if (transaction.affectsAvailableBalance) {
      effects += transaction.signedMinor;
    }
  }

  return PersistedState(
    schemaVersion: kStateSchemaVersion,
    onboardingComplete: onboardingComplete,
    customer: CustomerProfile(
      id: 'KUMUSHA-DEMO-10482',
      firstName: 'Alex',
      lastName: 'Morgan',
      dateOfBirth: DateTime.utc(1994, 5, 14),
      createdAt: DateTime.utc(2024, 3, 12, 9),
      email: 'alex.morgan@demo.kumushapay.example',
      phone: '+1 (206) 555-0148',
      address: '184 Harbor Street, Apt 6, Seattle, WA 98101',
    ),
    account: BankAccount(
      id: 'acct-demo-everyday',
      name: 'Everyday',
      currencyCode: 'USD',
      openingBalanceMinor: AccountSummary.targetAvailableMinor - effects,
    ),
    card: VirtualCard(
      id: 'card-demo-4829',
      holderName: 'ALEX MORGAN',
      last4: '4829',
      expiryMonth: 9,
      expiryYear: 2028,
      status: CardStatus.active,
      dailyLimitMinor: 150000,
      issuedAt: DateTime.utc(2024, 3, 12, 9),
      productName: 'Kumusha Virtual Debit',
    ),
    transactions: transactions,
    wallet: null,
    verification: VerificationSession.empty,
    notifications: [
      AppNotification(
        id: 'ntf-welcome',
        type: AppNotificationType.welcome,
        title: 'Welcome to Kumusha Pay',
        body:
            'This is a demonstration account. No real money is held or moved.',
        createdAt: clock.subtract(const Duration(days: 1, hours: 2)),
        read: false,
        route: '/dashboard',
      ),
    ],
    demo: DemoConfiguration.standard,
    themePreference: NovaThemePreference.system,
    balanceHidden: false,
    notificationsEnabled: true,
  );
}
