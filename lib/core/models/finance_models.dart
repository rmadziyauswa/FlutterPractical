enum TransactionDirection { incoming, outgoing }

enum TransactionStatus { completed, pending, declined }

extension TransactionStatusLabel on TransactionStatus {
  String get label => switch (this) {
    TransactionStatus.completed => 'Completed',
    TransactionStatus.pending => 'Pending',
    TransactionStatus.declined => 'Declined',
  };
}

enum SpendingCategory {
  shopping,
  groceries,
  dining,
  transport,
  entertainment,
  utilities,
  income,
  refunds,
}

extension SpendingCategoryLabel on SpendingCategory {
  String get label => switch (this) {
    SpendingCategory.shopping => 'Shopping',
    SpendingCategory.groceries => 'Groceries',
    SpendingCategory.dining => 'Dining',
    SpendingCategory.transport => 'Transport',
    SpendingCategory.entertainment => 'Entertainment',
    SpendingCategory.utilities => 'Utilities',
    SpendingCategory.income => 'Income',
    SpendingCategory.refunds => 'Refunds',
  };

  bool get isSpending => switch (this) {
    SpendingCategory.income || SpendingCategory.refunds => false,
    _ => true,
  };
}

class CustomerProfile {
  const CustomerProfile({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.dateOfBirth,
    required this.createdAt,
    required this.email,
    required this.phone,
    required this.address,
  });

  final String id;
  final String firstName;
  final String lastName;
  final DateTime dateOfBirth;
  final DateTime createdAt;
  final String email;
  final String phone;
  final String address;

  String get fullName => '$firstName $lastName';
  String get initials => '${firstName[0]}${lastName[0]}'.toUpperCase();

  CustomerProfile copyWith({
    String? id,
    String? firstName,
    String? lastName,
    DateTime? dateOfBirth,
    DateTime? createdAt,
    String? email,
    String? phone,
    String? address,
  }) {
    return CustomerProfile(
      id: id ?? this.id,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      createdAt: createdAt ?? this.createdAt,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      address: address ?? this.address,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'firstName': firstName,
    'lastName': lastName,
    'dateOfBirth': dateOfBirth.toIso8601String(),
    'createdAt': createdAt.toIso8601String(),
    'email': email,
    'phone': phone,
    'address': address,
  };

  factory CustomerProfile.fromJson(Map<String, Object?> json) {
    return CustomerProfile(
      id: json['id']! as String,
      firstName: json['firstName']! as String,
      lastName: json['lastName']! as String,
      dateOfBirth: DateTime.parse(json['dateOfBirth']! as String),
      createdAt: DateTime.parse(json['createdAt']! as String),
      email: json['email']! as String,
      phone: json['phone']! as String,
      address: json['address']! as String,
    );
  }
}

class BankAccount {
  const BankAccount({
    required this.id,
    required this.name,
    required this.currencyCode,
    required this.openingBalanceMinor,
  });

  final String id;
  final String name;
  final String currencyCode;

  /// Balance before any seeded or recorded transaction is applied.
  final int openingBalanceMinor;

  BankAccount copyWith({
    String? id,
    String? name,
    String? currencyCode,
    int? openingBalanceMinor,
  }) {
    return BankAccount(
      id: id ?? this.id,
      name: name ?? this.name,
      currencyCode: currencyCode ?? this.currencyCode,
      openingBalanceMinor: openingBalanceMinor ?? this.openingBalanceMinor,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'currencyCode': currencyCode,
    'openingBalanceMinor': openingBalanceMinor,
  };

  factory BankAccount.fromJson(Map<String, Object?> json) {
    return BankAccount(
      id: json['id']! as String,
      name: json['name']! as String,
      currencyCode: json['currencyCode']! as String,
      openingBalanceMinor: (json['openingBalanceMinor']! as num).toInt(),
    );
  }
}

enum CardStatus { active, frozen }

class VirtualCard {
  const VirtualCard({
    required this.id,
    required this.holderName,
    required this.last4,
    required this.expiryMonth,
    required this.expiryYear,
    required this.status,
    required this.dailyLimitMinor,
    required this.issuedAt,
    required this.productName,
  });

  final String id;
  final String holderName;
  final String last4;
  final int expiryMonth;
  final int expiryYear;
  final CardStatus status;
  final int dailyLimitMinor;
  final DateTime issuedAt;
  final String productName;

  bool get isFrozen => status == CardStatus.frozen;

  VirtualCard copyWith({
    String? id,
    String? holderName,
    String? last4,
    int? expiryMonth,
    int? expiryYear,
    CardStatus? status,
    int? dailyLimitMinor,
    DateTime? issuedAt,
    String? productName,
  }) {
    return VirtualCard(
      id: id ?? this.id,
      holderName: holderName ?? this.holderName,
      last4: last4 ?? this.last4,
      expiryMonth: expiryMonth ?? this.expiryMonth,
      expiryYear: expiryYear ?? this.expiryYear,
      status: status ?? this.status,
      dailyLimitMinor: dailyLimitMinor ?? this.dailyLimitMinor,
      issuedAt: issuedAt ?? this.issuedAt,
      productName: productName ?? this.productName,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'holderName': holderName,
    'last4': last4,
    'expiryMonth': expiryMonth,
    'expiryYear': expiryYear,
    'status': status.name,
    'dailyLimitMinor': dailyLimitMinor,
    'issuedAt': issuedAt.toIso8601String(),
    'productName': productName,
  };

  factory VirtualCard.fromJson(Map<String, Object?> json) {
    return VirtualCard(
      id: json['id']! as String,
      holderName: json['holderName']! as String,
      last4: json['last4']! as String,
      expiryMonth: (json['expiryMonth']! as num).toInt(),
      expiryYear: (json['expiryYear']! as num).toInt(),
      status: CardStatus.values.byName(json['status']! as String),
      dailyLimitMinor: (json['dailyLimitMinor']! as num).toInt(),
      issuedAt: DateTime.parse(json['issuedAt']! as String),
      productName: json['productName']! as String,
    );
  }
}

class BankTransaction {
  const BankTransaction({
    required this.id,
    required this.merchant,
    required this.category,
    required this.amountMinor,
    required this.direction,
    required this.status,
    required this.occurredAt,
    required this.currencyCode,
    required this.paymentMethod,
    required this.reference,
  });

  final String id;
  final String merchant;
  final SpendingCategory category;
  final int amountMinor;
  final TransactionDirection direction;
  final TransactionStatus status;
  final DateTime occurredAt;
  final String currencyCode;
  final String paymentMethod;
  final String reference;

  int get signedMinor =>
      direction == TransactionDirection.incoming ? amountMinor : -amountMinor;

  bool get affectsAvailableBalance =>
      status == TransactionStatus.completed ||
      (status == TransactionStatus.pending &&
          direction == TransactionDirection.outgoing);

  Map<String, Object?> toJson() => {
    'id': id,
    'merchant': merchant,
    'category': category.name,
    'amountMinor': amountMinor,
    'direction': direction.name,
    'status': status.name,
    'occurredAt': occurredAt.toIso8601String(),
    'currencyCode': currencyCode,
    'paymentMethod': paymentMethod,
    'reference': reference,
  };

  factory BankTransaction.fromJson(Map<String, Object?> json) {
    return BankTransaction(
      id: json['id']! as String,
      merchant: json['merchant']! as String,
      category: SpendingCategory.values.byName(json['category']! as String),
      amountMinor: (json['amountMinor']! as num).toInt(),
      direction: TransactionDirection.values.byName(
        json['direction']! as String,
      ),
      status: TransactionStatus.values.byName(json['status']! as String),
      occurredAt: DateTime.parse(json['occurredAt']! as String),
      currencyCode: json['currencyCode']! as String,
      paymentMethod: json['paymentMethod']! as String,
      reference: json['reference']! as String,
    );
  }
}

/// Inclusive bounds for the fictional daily spending limit control.
class CardLimitBounds {
  const CardLimitBounds._();

  static const int minMinor = 5000;
  static const int maxMinor = 500000;
  static const int stepMinor = 5000;

  static int clamp(int minor) {
    final stepped = (minor / stepMinor).round() * stepMinor;
    if (stepped < minMinor) return minMinor;
    if (stepped > maxMinor) return maxMinor;
    return stepped;
  }
}
