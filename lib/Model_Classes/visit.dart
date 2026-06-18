class Visit {
  final String visitId;
  final String patientId;
  final String doctorId;
  final DateTime visitDate;
  final double consultationFee;
  final bool isPaid;
  final String? appointmentId;
  final String? patientName;
  final String? doctorName;

  Visit({
    required this.visitId,
    required this.patientId,
    required this.doctorId,
    required this.visitDate,
    this.consultationFee = 0,
    this.isPaid = false,
    this.appointmentId,
    this.patientName,
    this.doctorName,
  });

  Map<String, dynamic> toJson() {
    return {
      'visit_id': visitId,
      'patient_id': patientId,
      'doctor_id': doctorId,
      'visit_date': visitDate.toIso8601String(),
      'consultation_fee': consultationFee,
      'is_paid': isPaid,
      if (appointmentId != null) 'appointment_id': appointmentId,
    };
  }

  factory Visit.fromJson(Map<String, dynamic> json) {
    return Visit(
      visitId: _s(json['record_id'] ?? json['visit_id'] ?? json['visitId'] ?? json['_id'] ?? ''),
      patientId: _s(json['patient_id'] ?? json['patientId'] ?? ''),
      doctorId: _s(json['doctor_id'] ?? json['doctorId'] ?? ''),
      visitDate: _parseDate(json['visit_date'] ?? json['visitDate']),
      consultationFee: _toDouble(json['financials']?['consultation_fee'] ?? json['consultation_fee'] ?? json['consultationFee'] ?? 0),
      isPaid: json['financials']?['is_paid'] ?? json['is_paid'] ?? json['isPaid'] ?? false,
      appointmentId: _s(json['appointment_id'] ?? json['appointmentId']),
      patientName: _s(json['patient_name'] ?? ''),
      doctorName: _s(json['doctor_name'] ?? ''),
    );
  }

  static String _s(dynamic v) => v?.toString() ?? '';
  static double _toDouble(dynamic v) {
    if (v == null) return 0.0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0.0;
  }
  static DateTime _parseDate(dynamic v) {
    if (v == null) return DateTime.now();
    if (v is DateTime) return v;
    return DateTime.tryParse(v.toString()) ?? DateTime.now();
  }
}
