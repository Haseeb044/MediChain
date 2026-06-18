import 'ApiService.dart';

class PrescriptionDBLayer {
  final ApiService _api = ApiService.instance;

  Future<List<Map<String, dynamic>>> getPatientPrescriptions(String patientId) async {
    try {
      final res = await _api.get('/health-records', queryParams: {
        'patient_id': patientId,
        'type': 'prescription',
      });
      if (res is List) return res.cast<Map<String, dynamic>>();
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<String> createPrescription({
    required String patientId,
    required String doctorId,
    String? visitId,
    required List<Map<String, dynamic>> medicines,
    required String diagnosis,
    required String additionalNotes,
    String? followUpDate,
    String? actorUserId,
  }) async {
    final body = <String, dynamic>{
      'patient_id': patientId,
      'doctor_id': doctorId,
      'medicines': medicines,
      'clinical_summary': {
        'diagnosis': diagnosis,
        'notes': additionalNotes,
      },
    };
    if (followUpDate != null) {
      body['clinical_summary']['follow_up_date'] = followUpDate;
    }
    if (visitId != null) body['appointment_id'] = visitId;

    final res = await _api.post('/health-records', body);
    if (res is Map && res['record_id'] != null) {
      return res['record_id'].toString();
    }
    throw Exception('Failed to create prescription');
  }
}
