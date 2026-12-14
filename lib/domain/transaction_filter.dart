import '../core/models/finance_models.dart';

enum TransactionDateRange { all, days7, days30, days90 }

class TransactionQuery {
  const TransactionQuery({
    this.text = '',
    this.dateRange = TransactionDateRange.all,
    this.category,
    this.direction,
    this.status,
  });

  final String text;
  final TransactionDateRange dateRange;
  final SpendingCategory? category;
  final TransactionDirection? direction;
  final TransactionStatus? status;

  bool get isActive =>
      text.trim().isNotEmpty ||
      dateRange != TransactionDateRange.all ||
      category != null ||
      direction != null ||
      status != null;

  TransactionQuery copyWith({
    String? text,
    TransactionDateRange? dateRange,
    SpendingCategory? category,
    bool clearCategory = false,
    TransactionDirection? direction,
    bool clearDirection = false,
    TransactionStatus? status,
    bool clearStatus = false,
  }) {
    return TransactionQuery(
      text: text ?? this.text,
      dateRange: dateRange ?? this.dateRange,
      category: clearCategory ? null : (category ?? this.category),
      direction: clearDirection ? null : (direction ?? this.direction),
      status: clearStatus ? null : (status ?? this.status),
    );
  }
}

class TransactionFilter {
  const TransactionFilter._();

  static List<BankTransaction> apply(
    List<BankTransaction> transactions,
    TransactionQuery query,
    DateTime now,
  ) {
    final needle = query.text.trim().toLowerCase();
    final start = _start(query.dateRange, now);
    final matched = [
      for (final transaction in transactions)
        if (_matches(transaction, needle, start, query)) transaction,
    ]..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    return matched;
  }

  static Map<DateTime, List<BankTransaction>> groupByDay(
    List<BankTransaction> transactions,
  ) {
    final grouped = <DateTime, List<BankTransaction>>{};
    for (final transaction in transactions) {
      final day = DateTime(
        transaction.occurredAt.year,
        transaction.occurredAt.month,
        transaction.occurredAt.day,
      );
      grouped.putIfAbsent(day, () => []).add(transaction);
    }
    return grouped;
  }

  static bool _matches(
    BankTransaction transaction,
    String needle,
    DateTime? start,
    TransactionQuery query,
  ) {
    if (needle.isNotEmpty &&
        !transaction.merchant.toLowerCase().contains(needle) &&
        !transaction.reference.toLowerCase().contains(needle)) {
      return false;
    }
    if (start != null && transaction.occurredAt.isBefore(start)) return false;
    if (query.category != null && transaction.category != query.category) {
      return false;
    }
    if (query.direction != null && transaction.direction != query.direction) {
      return false;
    }
    if (query.status != null && transaction.status != query.status) {
      return false;
    }
    return true;
  }

  static DateTime? _start(TransactionDateRange range, DateTime now) {
    final days = switch (range) {
      TransactionDateRange.all => null,
      TransactionDateRange.days7 => 7,
      TransactionDateRange.days30 => 30,
      TransactionDateRange.days90 => 90,
    };
    if (days == null) return null;
    final today = DateTime(now.year, now.month, now.day);
    return today.subtract(Duration(days: days - 1));
  }
}
