import 'user.dart';
import 'hospital.dart';

enum StaffType { nurse, receptionist, technician, pharmacist, administrator }

class Staff extends User {
  final String staffId;
  final String staffType;
  final String department;
  final Hospital hospital;
  final String shift;
  final DateTime joiningDate;

  Staff({
    required this.staffId,
    required super.userId,
    required super.email,
    super.fullName = '',
    super.phoneNumber,
    required super.createdAt,
    this.staffType = '',
    this.department = '',
    Hospital? hospital,
    this.shift = '',
    DateTime? joiningDate,
    super.isActive,
  }) : hospital = hospital ?? Hospital(hospitalId: ''),
       joiningDate = joiningDate ?? DateTime.now(),
       super(role: UserRole.staff);

  Staff.fromJson(Map<String, dynamic> json)
      : staffId = (json['staff_id'] ?? json['staffId'] ?? json['_id'] ?? '').toString(),
        staffType = (json['staff_type'] ?? json['staffType'] ?? '').toString(),
        department = (json['department'] ?? '').toString(),
        hospital = Hospital.fromJson(json),
        shift = (json['shift'] ?? '').toString(),
        joiningDate = _parseDate(json['joining_date'] ?? json['joiningDate']),
        super(
          userId: (json['user_id'] ?? json['userId'] ?? '').toString(),
          email: (json['email'] ?? json['users']?['email'] ?? '').toString(),
          fullName: (json['full_name'] ?? json['fullName'] ?? json['users']?['full_name'] ?? '').toString(),
          phoneNumber: (json['phone_number'] ?? json['phoneNumber'] ?? json['users']?['phone_number'] ?? '').toString(),
          role: UserRole.staff,
          createdAt: _parseDate(json['created_at'] ?? json['createdAt']),
          isActive: json['is_active'] ?? json['isActive'] ?? true,
        );

  @override
  Map<String, dynamic> toJson() {
    return {
      'staff_id': staffId,
      'user_id': userId,
      'email': email,
      'full_name': fullName,
      'phone_number': phoneNumber,
      'staff_type': staffType,
      'department': department,
      'hospital': hospital.toJson(),
      'shift': shift,
      'joining_date': joiningDate.toIso8601String(),
      'is_active': isActive,
    };
  }

  static DateTime _parseDate(dynamic v) {
    if (v == null) return DateTime.now();
    if (v is DateTime) return v;
    return DateTime.tryParse(v.toString()) ?? DateTime.now();
  }
}
