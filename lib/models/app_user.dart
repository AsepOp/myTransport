import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a user document in `users/{userId}`.
class AppUser {
  final String userId;
  final String fullName;
  final String email;
  final String role; // 'passenger' or 'simulator'
  final List<String> favoriteRoutes;
  final DateTime createdAt;

  const AppUser({
    required this.userId,
    required this.fullName,
    required this.email,
    this.role = 'passenger',
    this.favoriteRoutes = const [],
    required this.createdAt,
  });

  bool get isSimulator => role == 'simulator';

  AppUser copyWith({
    String? fullName,
    String? email,
    String? role,
    List<String>? favoriteRoutes,
  }) {
    return AppUser(
      userId: userId,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      role: role ?? this.role,
      favoriteRoutes: favoriteRoutes ?? this.favoriteRoutes,
      createdAt: createdAt,
    );
  }

  factory AppUser.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return AppUser.fromMap(doc.id, data);
  }

  factory AppUser.fromMap(String id, Map<String, dynamic> data) {
    final rawFavs = data['favoriteRoutes'];
    final favs = rawFavs is List
        ? rawFavs.map((e) => e.toString()).toList()
        : <String>[];
    final rawCreatedAt = data['createdAt'];
    final created = rawCreatedAt is Timestamp
        ? rawCreatedAt.toDate()
        : (rawCreatedAt is DateTime ? rawCreatedAt : DateTime.now());

    return AppUser(
      userId: (data['userId'] as String?) ?? id,
      fullName: (data['fullName'] as String?) ?? 'Commuter',
      email: (data['email'] as String?) ?? '',
      role: (data['role'] as String?) ?? 'passenger',
      favoriteRoutes: favs,
      createdAt: created,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'fullName': fullName,
      'email': email,
      'role': role,
      'favoriteRoutes': favoriteRoutes,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
