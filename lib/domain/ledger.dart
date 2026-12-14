import '../core/models/finance_models.dart';
import '../core/models/persisted_state.dart';

enum SpendingRange { days7, days30, days90 }

extension SpendingRangeLabel on SpendingRange {
  String get label => switch (this) {
    SpendingRange.days7 => '7D',
    SpendingRange.days30 => '30D',
    SpendingRange.days90 => '90D',
  };

  int get days => switch (this) {
    SpendingRange.days7 => 7,
    SpendingRange.days30 => 30,
    SpendingRange.days90 => 90,
  };
}

class AccountSummary {
  const AccountSummary({
    required this.availableMinor,
    required this.incomeThisMonthMinor,
    required this.spendingThisMonthMinor,
    required this.currencyCode,
  });

  final int availableMinor;
  final int incomeThisMonthMinor;
  final int spendingThisMonthMinor;
  final String currencyCode;

  static const targetAvailableMinor = 1248050;
  static const targetIncomeMinor = 625000;
  static const targetSpendingMinor = 284075;

  static AccountSummary compute(PersistedState state, DateTime now) {
    var delta = 0;
    var income = 0;
    var spending = 0;
    for (final transaction in state.transactions) {
      if (transaction.affectsAvailableBalance) {
        delta += transaction.signedMinor;
      }
      final sameMonth =
          transaction.occurredAt.year == now.year &&
          transaction.occurredAt.month == now.month;
      if (!sameMonth || transaction.status != TransactionStatus.completed) {
        continue;
      }
      if (transaction.direction == TransactionDirection.incoming) {
        income += transaction.amountMinor;
      } else if (transaction.category.isSpending) {
        spending += transaction.amountMinor;
      }
    }
    return AccountSummary(
      availableMinor: state.account.openingBalanceMinor + delta,
      incomeThisMonthMinor: income,
      spendingThisMonthMinor: spending,
      currencyCode: state.account.currencyCode,
    );
  }
}

class CategorySlice {
  const CategorySlice({
    required this.category,
    required this.amountMinor,
    required this.fraction,
  });

  final SpendingCategory category;
  final int amountMinor;
  final double fraction;
}

class SpendingBucket {
  const SpendingBucket({required this.label, required this.amountMinor});

  final String label;
  final int amountMinor;
}

class SpendingReport {
  const SpendingReport({
    required this.totalMinor,
    required this.slices,
    required this.buckets,
  });

  final int totalMinor;
  final List<CategorySlice> slices;
  final List<SpendingBucket> buckets;

  static const empty = SpendingReport(totalMinor: 0, slices: [], buckets: []);
}

class Ledger {
  const Ledger._();

  static int availableBalance(PersistedState state) {
    var total = state.account.openingBalanceMinor;
    for (final transaction in state.transactions) {
      if (transaction.affectsAvailableBalance) {
        total += transaction.signedMinor;
      }
    }
    return total;
  }

  static List<BankTransaction> spendingInRange(
    List<BankTransaction> transactions,
    DateTime now,
    SpendingRange range,
  ) {
    final start = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: range.days - 1));
    return [
      for (final transaction in transactions)
        if (_isSpending(transaction) && !transaction.occurredAt.isBefore(start))
          transaction,
    ];
  }

  static SpendingReport report(
    List<BankTransaction> transactions,
    DateTime now,
    SpendingRange range,
  ) {
    final items = spendingInRange(transactions, now, range);
    final totals = <SpendingCategory, int>{};
    var total = 0;
    for (final transaction in items) {
      totals[transaction.category] =
          (totals[transaction.category] ?? 0) + transaction.amountMinor;
      total += transaction.amountMinor;
    }
    const order = [
      SpendingCategory.shopping,
      SpendingCategory.groceries,
      SpendingCategory.dining,
      SpendingCategory.transport,
      SpendingCategory.entertainment,
      SpendingCategory.utilities,
    ];
    final slices = [
      for (final category in order)
        if ((totals[category] ?? 0) > 0)
          CategorySlice(
            category: category,
            amountMinor: totals[category]!,
            fraction: total == 0 ? 0 : totals[category]! / total,
          ),
    ]..sort((a, b) => b.amountMinor.compareTo(a.amountMinor));

    return SpendingReport(
      totalMinor: total,
      slices: slices,
      buckets: _buckets(items, now, range),
    );
  }

  static List<SpendingBucket> _buckets(
    List<BankTransaction> items,
    DateTime now,
    SpendingRange range,
  ) {
    final today = DateTime(now.year, now.month, now.day);
    if (range == SpendingRange.days7) {
      return [
        for (var offset = 6; offset >= 0; offset--)
          SpendingBucket(
            label: _weekday(today.subtract(Duration(days: offset))),
            amountMinor: _sumOn(items, today.subtract(Duration(days: offset))),
          ),
      ];
    }
    final bucketCount = range == SpendingRange.days30 ? 6 : 6;
    final span = range.days ~/ bucketCount;
    return [
      for (var index = 0; index < bucketCount; index++)
        SpendingBucket(
          label: 'W${index + 1}',
          amountMinor: _sumBetween(
            items,
            today.subtract(Duration(days: range.days - 1 - index * span)),
            today.subtract(
              Duration(days: range.days - 1 - (index + 1) * span + 1),
            ),
          ),
        ),
    ];
  }

  static int _sumOn(List<BankTransaction> items, DateTime day) {
    var total = 0;
    for (final transaction in items) {
      final occurred = transaction.occurredAt;
      if (occurred.year == day.year &&
          occurred.month == day.month &&
          occurred.day == day.day) {
        total += transaction.amountMinor;
      }
    }
    return total;
  }

  static int _sumBetween(
    List<BankTransaction> items,
    DateTime start,
    DateTime end,
  ) {
    final from = DateTime(start.year, start.month, start.day);
    final to = DateTime(end.year, end.month, end.day, 23, 59, 59);
    var total = 0;
    for (final transaction in items) {
      if (!transaction.occurredAt.isBefore(from) &&
          !transaction.occurredAt.isAfter(to)) {
        total += transaction.amountMinor;
      }
    }
    return total;
  }

  static bool _isSpending(BankTransaction transaction) {
    return transaction.status == TransactionStatus.completed &&
        transaction.direction == TransactionDirection.outgoing &&
        transaction.category.isSpending;
  }

  static String _weekday(DateTime date) {
    const labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return labels[date.weekday - 1];
  }
}
