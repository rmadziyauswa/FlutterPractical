enum AppNotificationType {
  welcome,
  verificationStarted,
  verificationCompleted,
  verificationAttention,
  verificationPending,
  cardFrozen,
  cardUnfrozen,
  walletAdded,
  walletRemoved,
  spendingLimitChanged,
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.read,
    required this.route,
  });

  final String id;
  final AppNotificationType type;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool read;
  final String route;

  AppNotification copyWith({bool? read}) {
    return AppNotification(
      id: id,
      type: type,
      title: title,
      body: body,
      createdAt: createdAt,
      read: read ?? this.read,
      route: route,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'type': type.name,
    'title': title,
    'body': body,
    'createdAt': createdAt.toIso8601String(),
    'read': read,
    'route': route,
  };

  factory AppNotification.fromJson(Map<String, Object?> json) {
    return AppNotification(
      id: json['id']! as String,
      type: AppNotificationType.values.byName(json['type']! as String),
      title: json['title']! as String,
      body: json['body']! as String,
      createdAt: DateTime.parse(json['createdAt']! as String),
      read: json['read']! as bool,
      route: json['route']! as String,
    );
  }
}
