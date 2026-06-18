enum UserRole { doctor, staff, patient, admin }

class User {
  final String userId;
  final String email;
  final String fullName;
  final String phoneNumber;
  final UserRole role;
  final DateTime createdAt;
  final bool isActive;

  User({
    required this.userId,
    required this.email,
    required this.fullName,
    this.phoneNumber = '',
    required this.role,
    required this.createdAt,
    this.isActive = true,
  });

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'email': email,
      'full_name': fullName,
      'phone_number': phoneNumber,
      'role': role.name,
      'created_at': createdAt.toIso8601String(),
      'is_active': isActive,
    };
  }

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      userId: _s(json['user_id'] ?? json['userId'] ?? json['_id'] ?? ''),
      email: _s(json['email'] ?? ''),
      fullName: _s(json['full_name'] ?? json['fullName'] ?? ''),
      phoneNumber: _s(json['phone_number'] ?? json['phoneNumber'] ?? ''),
      role: _parseRole(_s(json['role'] ?? 'patient')),
      createdAt: _parseDate(json['created_at'] ?? json['createdAt']),
      isActive: json['is_active'] ?? json['isActive'] ?? true,
    );
  }

  static UserRole _parseRole(String role) {
    try {
      return UserRole.values.firstWhere((e) => e.name == role.toLowerCase());
    } catch (_) {
      return UserRole.patient;
    }
  }

  static String _s(dynamic v) => v?.toString() ?? '';
  static DateTime _parseDate(dynamic v) {
    if (v == null) return DateTime.now();
    if (v is DateTime) return v;
    return DateTime.tryParse(v.toString()) ?? DateTime.now();
  }
}
