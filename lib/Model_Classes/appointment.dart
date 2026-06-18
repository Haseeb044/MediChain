class Appointment {
  final String appointmentId;
  final String patientId;
  final String doctorId;
  final String hospitalId;
  final DateTime appointmentDate;
  final String reason;
  final String status;
  final String? notes;
  final DateTime createdAt;
  final String? timeSlot;
  final String? rawSymptoms;
  final String? aiClassifiedSpecialty;
  final String? aiUrgencyLevel;
  final bool? isCritical;
  final int? predictedWaitTimeMins;

  Appointment({
    required this.appointmentId,
    this.patientId = '',
    this.doctorId = '',
    this.hospitalId = '',
    required this.appointmentDate,
    this.reason = '',
    this.status = 'scheduled',
    this.notes,
    required this.createdAt,
    this.timeSlot,
    this.rawSymptoms,
    this.aiClassifiedSpecialty,
    this.aiUrgencyLevel,
    this.isCritical,
    this.predictedWaitTimeMins,
  });

  Map<String, dynamic> toJson() {
    return {
      'appointment_id': appointmentId,
      'patient_id': patientId,
      'doctor_id': doctorId,
      'hospital_id': hospitalId,
      'appointment_date': appointmentDate.toIso8601String(),
      'time_slot': timeSlot,
      'reason': reason,
      'status': status,
      'notes': notes,
      'raw_symptoms': rawSymptoms,
      'ai_classified_specialty': aiClassifiedSpecialty,
      'ai_urgency_level': aiUrgencyLevel,
      'is_critical': isCritical,
      'predicted_wait_time_mins': predictedWaitTimeMins,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Appointment.fromJson(Map<String, dynamic> json) {
    return Appointment(
      appointmentId: _s(json['appointment_id'] ?? json['appointmentId'] ?? json['_id'] ?? ''),
      patientId: _s(json['patient_id'] ?? json['patientId'] ?? ''),
      doctorId: _s(json['doctor_id'] ?? json['doctorId'] ?? ''),
      hospitalId: _s(json['hospital_id'] ?? json['hospitalId'] ?? ''),
      appointmentDate: _parseDate(json['appointment_date'] ?? json['appointmentDate']),
      reason: _s(json['reason'] ?? ''),
      status: _s(json['status'] ?? 'scheduled'),
      notes: _s(json['notes']),
      timeSlot: _s(json['time_slot'] ?? json['timeSlot']),
      rawSymptoms: _s(json['raw_symptoms'] ?? json['rawSymptoms']),
      aiClassifiedSpecialty: _s(json['ai_classified_specialty'] ?? json['aiClassifiedSpecialty']),
      aiUrgencyLevel: _s(json['ai_urgency_level'] ?? json['aiUrgencyLevel']),
      isCritical: json['is_critical'] ?? json['isCritical'] ?? false,
      predictedWaitTimeMins: json['predicted_wait_time_mins'] ?? json['predictedWaitTimeMins'] ?? 0,
      createdAt: _parseDate(json['created_at'] ?? json['createdAt']),
    );
  }

  static String _s(dynamic v) => v?.toString() ?? '';
  static DateTime _parseDate(dynamic v) {
    if (v == null) return DateTime.now();
    if (v is DateTime) return v;
    return DateTime.tryParse(v.toString()) ?? DateTime.now();
  }
}
