enum NotificationType {
  session,
  goal,
  achievement,
  system;

  static NotificationType fromWire(Object? v) => NotificationType.values
      .firstWhere((t) => t.name == v, orElse: () => NotificationType.system);
}

/// In-app notification. Stored at `users/{uid}/notifications/{id}`.
///
/// Ids are deterministic (e.g. `session_{sessionId}`, `goal_{goalId}_{period}`)
/// so the same event can never create two notifications, even when written by
/// both the VR app and the phone.
class AppNotification {
  final String id;
  final NotificationType type;
  final String title;
  final String body;
  final bool read;
  final DateTime createdAt;
  final String? sessionId;

  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.read,
    required this.createdAt,
    this.sessionId,
  });

  AppNotification markRead() => AppNotification(
        id: id,
        type: type,
        title: title,
        body: body,
        read: true,
        createdAt: createdAt,
        sessionId: sessionId,
      );

  Map<String, dynamic> toMap() => {
        'type': type.name,
        'title': title,
        'body': body,
        'read': read,
        'createdAt': createdAt,
        'sessionId': sessionId,
      };

  factory AppNotification.fromMap(String id, Map<String, dynamic> m) =>
      AppNotification(
        id: id,
        type: NotificationType.fromWire(m['type']),
        title: m['title'] as String? ?? '',
        body: m['body'] as String? ?? '',
        read: m['read'] as bool? ?? false,
        createdAt: m['createdAt'] as DateTime? ?? DateTime.now(),
        sessionId: m['sessionId'] as String?,
      );
}
