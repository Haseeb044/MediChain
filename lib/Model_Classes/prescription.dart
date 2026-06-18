class PrescriptionMedicine {
  final String name;
  final String dosage;
  final String frequency;
  final int? durationDays;
  final String instructions;

  PrescriptionMedicine({
    required this.name,
    required this.dosage,
    required this.frequency,
    this.durationDays,
    required this.instructions,
  });

  Map<String, dynamic> toJson() => {
        'medicine_name': name,
        'dosage': dosage,
        'frequency': frequency,
        'duration_days': durationDays,
        'instructions': instructions,
      };

  factory PrescriptionMedicine.fromJson(Map<dynamic, dynamic> json) {
    return PrescriptionMedicine(
      name: (json['medicine_name'] ?? json['name'] ?? '').toString(),
      dosage: (json['dosage'] ?? '').toString(),
      frequency: (json['frequency'] ?? '').toString(),
      durationDays: json['duration_days'] is int
          ? json['duration_days'] as int
          : int.tryParse((json['duration_days'] ?? '').toString()),
      instructions: (json['instructions'] ?? '').toString(),
    );
  }
}

class Prescription {
  final String prescriptionId;
  final String patientId;
  final String doctorId;
  final DateTime prescriptionDate;
  final String diagnosis;
  final String additionalNotes;
  final DateTime? followUpDate;
  final List<PrescriptionMedicine> medicines;

  Prescription({
    required this.prescriptionId,
    required this.patientId,
    required this.doctorId,
    required this.prescriptionDate,
    required this.diagnosis,
    required this.additionalNotes,
    this.followUpDate,
    required this.medicines,
  });

  Map<String, dynamic> toJson() {
    return {
      // Prefer snake_case for DB, provide tolerant mapping
      'prescription_id': prescriptionId,
      'patient_id': patientId,
      'doctor_id': doctorId,
      'prescription_date': prescriptionDate.toIso8601String(),
      'diagnosis': diagnosis,
      'additional_notes': additionalNotes,
      'follow_up_date': followUpDate?.toIso8601String(),
      'medicines': medicines.map((m) => m.toJson()).toList(),
    };
  }

  factory Prescription.fromJson(Map<dynamic, dynamic> json) {
    final medsRaw = (json['medicines'] as List? ?? []);
    return Prescription(
      prescriptionId: (json['prescription_id'] ?? json['prescriptionId']).toString(),
      patientId: (json['patient_id'] ?? json['patientId']).toString(),
      doctorId: (json['doctor_id'] ?? json['doctorId']).toString(),
      prescriptionDate: DateTime.tryParse(
              (json['prescription_date'] ?? json['prescriptionDate'] ?? json['created_at'] ?? '').toString()) ??
          DateTime.now(),
      diagnosis: (json['diagnosis'] ?? '').toString(),
      additionalNotes: (json['additional_notes'] ?? json['additionalNotes'] ?? '').toString(),
      followUpDate: json['follow_up_date'] != null
          ? DateTime.tryParse(json['follow_up_date'].toString())
          : json['followUpDate'] != null
              ? DateTime.tryParse(json['followUpDate'].toString())
              : null,
      medicines: medsRaw
          .map((e) => PrescriptionMedicine.fromJson(e as Map))
          .toList(),
    );
  }
}