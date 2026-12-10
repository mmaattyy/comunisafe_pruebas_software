class ActivityNotification {
  final String id;
  final String type; // 'like' | 'comment' | 'follow' | 'verified'
  final String title;
  final String description;
  final String createdAt;
  final bool read;
  final String group; // 'hoy' | 'semana'

  ActivityNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.createdAt,
    required this.read,
    required this.group,
  });

  ActivityNotification copyWith({
    String? id,
    String? type,
    String? title,
    String? description,
    String? createdAt,
    bool? read,
    String? group,
  }) {
    return ActivityNotification(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
      read: read ?? this.read,
      group: group ?? this.group,
    );
  }
}
