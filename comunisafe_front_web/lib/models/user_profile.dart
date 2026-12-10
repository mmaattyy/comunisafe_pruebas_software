class UserProfile {
  final String id;
  final String name;
  final String email;
  final String bio;
  final String location;
  final double latitude;
  final double longitude;
  final String since;
  final bool notificationsEnabled;
  final double notificationRadiusKm;
  final String role;

  UserProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.bio,
    required this.location,
    required this.latitude,
    required this.longitude,
    required this.since,
    required this.notificationsEnabled,
    required this.notificationRadiusKm,
    this.role = 'citizen',
  });

  UserProfile copyWith({
    String? id,
    String? name,
    String? email,
    String? bio,
    String? location,
    double? latitude,
    double? longitude,
    String? since,
    bool? notificationsEnabled,
    double? notificationRadiusKm,
    String? role,
  }) {
    return UserProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      bio: bio ?? this.bio,
      location: location ?? this.location,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      since: since ?? this.since,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      notificationRadiusKm: notificationRadiusKm ?? this.notificationRadiusKm,
      role: role ?? this.role,
    );
  }
}

class AuthorProfile {
  final String id;
  final String name;
  final String since;
  final int reportCount;

  AuthorProfile({
    required this.id,
    required this.name,
    required this.since,
    required this.reportCount,
  });
}
