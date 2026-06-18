import 'user.dart';

enum BloodGroup {
  APositive, ANegative,
  BPositive, BNegative,
  OPositive, ONegative,
  ABPositive, ABNegative
}

class Patient extends User {
  final String patientId;
  final DateTime dateOfBirth;
  final String gender;
  final BloodGroup bloodGroup;
  final String address;
  final String emergencyContactName;
  final String emergencyContactPhone;
  final String? assignedDoctorId;
  final DateTime registrationDate;
  final String? insuranceNumber;
  final String? allergies;
  final String? chronicDiseases;

  Patient({
    required this.patientId,
    required super.userId,
    required super.email,
    super.fullName = '',
    super.phoneNumber,
    required super.createdAt,
    DateTime? dateOfBirth,
    this.gender = '',
    this.bloodGroup = BloodGroup.OPositive,
    this.address = '',
    this.emergencyContactName = '',
    this.emergencyContactPhone = '',
    this.assignedDoctorId,
    DateTime? registrationDate,
    this.insuranceNumber,
    this.allergies,
    this.chronicDiseases,
    super.isActive,
  }) : registrationDate = registrationDate ?? DateTime.now(),
       dateOfBirth = dateOfBirth ?? DateTime.now(),
       super(role: UserRole.patient);

  Patient.fromJson(Map<String, dynamic> json)
      : patientId = _s(json['patient_id'] ?? json['patientId'] ?? json['_id'] ?? ''),
        dateOfBirth = _parseDate(json['date_of_birth'] ?? json['dateOfBirth']),
        gender = _s(json['gender'] ?? ''),
        bloodGroup = _parseBlood(json['blood_group'] ?? json['bloodGroup'] ?? ''),
        address = _s(json['address'] ?? ''),
        emergencyContactName = _s(json['emergency_contact']?['name'] ?? json['emergencyContactName'] ?? ''),
        emergencyContactPhone = _s(json['emergency_contact']?['phone'] ?? json['emergencyContactPhone'] ?? ''),
        assignedDoctorId = _s(json['assigned_doctor_id'] ?? json['assignedDoctorId']),
        registrationDate = _parseDate(json['registration_date'] ?? json['registrationDate']),
        insuranceNumber = _s(json['insurance_number'] ?? json['insuranceNumber']),
        allergies = _s(json['allergies']),
        chronicDiseases = _s(json['chronic_diseases'] ?? json['chronicDiseases']),
        super(
          userId: _s(json['user_id'] ?? json['userId'] ?? ''),
          email: _s(json['email'] ?? json['users']?['email'] ?? ''),
          fullName: _s(json['full_name'] ?? json['fullName'] ?? json['users']?['full_name'] ?? ''),
          phoneNumber: _s(json['phone_number'] ?? json['phoneNumber'] ?? json['users']?['phone_number'] ?? ''),
          role: UserRole.patient,
          createdAt: _parseDate(json['created_at'] ?? json['createdAt'] ?? json['registration_date']),
          isActive: json['is_active'] ?? json['isActive'] ?? true,
        );

  @override
  Map<String, dynamic> toJson() {
    return {
      'patient_id': patientId,
      'user_id': userId,
      'full_name': fullName,
      'email': email,
      'phone_number': phoneNumber,
      'date_of_birth': dateOfBirth.toIso8601String(),
      'gender': gender,
      'blood_group': bloodGroup.name,
      'address': address,
      'emergency_contact': {
        'name': emergencyContactName,
        'phone': emergencyContactPhone,
      },
      'assigned_doctor_id': assignedDoctorId,
      'registration_date': registrationDate.toIso8601String(),
      'insurance_number': insuranceNumber,
      'allergies': allergies,
      'chronic_diseases': chronicDiseases,
      'is_active': isActive,
    };
  }

  static String _s(dynamic v) => v?.toString() ?? '';
  static DateTime _parseDate(dynamic v) {
    if (v == null) return DateTime.now();
    if (v is DateTime) return v;
    return DateTime.tryParse(v.toString()) ?? DateTime.now();
  }
  static BloodGroup _parseBlood(dynamic v) {
    try {
      return BloodGroup.values.byName(v.toString());
    } catch (_) {
      return BloodGroup.OPositive;
    }
  }
}
