class Hospital {
  final String hospitalId;
  final String hospitalName;
  final String address;
  final String city;
  final String phoneNumber;
  final String email;
  final String licenseNumber;

  Hospital({
    required this.hospitalId,
    this.hospitalName = '',
    this.address = '',
    this.city = '',
    this.phoneNumber = '',
    this.email = '',
    this.licenseNumber = '',
  });

  Map<String, dynamic> toJson() {
    return {
      'hospital_id': hospitalId,
      'hospital_name': hospitalName,
      'address': address,
      'city': city,
      'phone_number': phoneNumber,
      'email': email,
      'license_number': licenseNumber,
    };
  }

  factory Hospital.fromJson(Map<String, dynamic> json) {
    return Hospital(
      hospitalId: (json['hospital_id'] ?? json['hospitalId'] ?? json['_id'] ?? '').toString(),
      hospitalName: (json['hospital_name'] ?? json['hospitalName'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      city: (json['city'] ?? '').toString(),
      phoneNumber: (json['phone_number'] ?? json['phoneNumber'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      licenseNumber: (json['license_number'] ?? json['licenseNumber'] ?? '').toString(),
    );
  }
}
