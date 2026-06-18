import 'ApiService.dart';

class HealthRecordDBLayer {
  final ApiService _api = ApiService.instance;

  /// Fetch health records by type: 'prescription', 'lab', 'visit', or null for all
  Future<List<Map<String, dynamic>>> fetchRecords({
    String? patientId,
    String? doctorId,
    String? type,
  }) async {
    final params = <String, String>{};
    if (patientId != null) params['patient_id'] = patientId;
    if (doctorId != null) params['doctor_id'] = doctorId;
    if (type != null) params['type'] = type;

    try {
      final res = await _api.get('/health-records', queryParams: params.isNotEmpty ? params : null);
      if (res is List) {
        return res.cast<Map<String, dynamic>>();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  /// Create a unified health record (can include medicines, lab_tests, financials)
  Future<Map<String, dynamic>> createRecord({
    required String patientId,
    required String doctorId,
    String? visitDate,
    String? appointmentId,
    Map<String, dynamic>? clinicalSummary,
    List<Map<String, dynamic>>? medicines,
    List<Map<String, dynamic>>? labTests,
    Map<String, dynamic>? financials,
  }) async {
    final body = <String, dynamic>{
      'patient_id': patientId,
      'doctor_id': doctorId,
    };
    if (visitDate != null) body['visit_date'] = visitDate;
    if (appointmentId != null) body['appointment_id'] = appointmentId;
    if (clinicalSummary != null) body['clinical_summary'] = clinicalSummary;
    if (medicines != null) body['medicines'] = medicines;
    if (labTests != null) body['lab_tests'] = labTests;
    if (financials != null) body['financials'] = financials;

    final res = await _api.post('/health-records', body);
    if (res is Map) return res as Map<String, dynamic>;
    return {};
  }

  /// Update existing health record
  Future<void> updateRecord(String recordId, Map<String, dynamic> data) async {
    await _api.put('/health-records/$recordId', data);
  }
}
