class Doctor {
  final String doctorId;
  final String userId;
  final String fullName;
  final String email;
  final String phoneNumber;
  final String specialization;
  final String qualification;
  final int experienceYears;
  final String licenseNumber;
  final String hospitalId;
  final List<String> availableDays;
  final String consultationFee;

  Doctor({
    required this.doctorId,
    this.userId = '',
    this.fullName = '',
    this.email = '',
    this.phoneNumber = '',
    this.specialization = '',
    this.qualification = '',
    this.experienceYears = 0,
    this.licenseNumber = '',
    this.hospitalId = '',
    this.availableDays = const [],
    this.consultationFee = '0',
  });

  Map<String, dynamic> toJson() {
    return {
      'doctor_id': doctorId,
      'user_id': userId,
      'full_name': fullName,
      'email': email,
      'phone_number': phoneNumber,
      'specialization': specialization,
      'qualification': qualification,
      'experience_years': experienceYears,
      'license_number': licenseNumber,
      'hospital_id': hospitalId,
      'available_days': availableDays,
      'consultation_fee': consultationFee,
    };
  }

  factory Doctor.fromJson(Map<String, dynamic> json) {
    return Doctor(
      doctorId: _s(json['doctor_id'] ?? json['doctorId'] ?? json['_id'] ?? ''),
      userId: _s(json['user_id'] ?? json['userId'] ?? ''),
      fullName: _s(json['full_name'] ?? json['fullName'] ?? json['users']?['full_name'] ?? ''),
      email: _s(json['email'] ?? json['users']?['email'] ?? ''),
      phoneNumber: _s(json['phone_number'] ?? json['phoneNumber'] ?? json['users']?['phone_number'] ?? ''),
      specialization: _s(json['specialization'] ?? ''),
      qualification: _s(json['qualification'] ?? ''),
      experienceYears: json['experience_years'] ?? json['experienceYears'] ?? 0,
      licenseNumber: _s(json['license_number'] ?? json['licenseNumber'] ?? ''),
      hospitalId: _s(json['hospital_id'] ?? json['hospitalId'] ?? ''),
      availableDays: json['available_days'] != null
          ? List<String>.from(json['available_days'] as List)
          : json['availableDays'] != null
              ? List<String>.from(json['availableDays'] as List)
              : [],
      consultationFee: (json['consultation_fee'] ?? json['consultationFee'] ?? '0').toString(),
    );
  }

  static String _s(dynamic v) => v?.toString() ?? '';
}
