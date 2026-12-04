/// Authenticated user domain model shared across auth, profile, and dashboard.
class UserModel {
  const UserModel({
    required this.id,
    required this.email,
    this.fullName,
  });

  final String id;
  final String email;
  final String? fullName;

  /// Returns the user's full name, or the email local-part if fullName is blank.
  String get displayName {
    final trimmed = fullName?.trim() ?? '';
    if (trimmed.isNotEmpty) return trimmed;
    if (email.contains('@')) return email.split('@').first;
    return 'Pengguna';
  }

  /// Single uppercase initial character for avatar display.
  String get initial {
    final name = displayName.trim();
    if (name.isEmpty) return 'L';
    return name[0].toUpperCase();
  }

  UserModel copyWith({String? id, String? email, String? fullName}) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is UserModel &&
            runtimeType == other.runtimeType &&
            id == other.id &&
            email == other.email &&
            fullName == other.fullName;
  }

  @override
  int get hashCode => Object.hash(id, email, fullName);
}
