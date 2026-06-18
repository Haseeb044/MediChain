import 'ApiService.dart';

class MedicalRecordDBLayer2 {
  final ApiService _api = ApiService.instance;

  Future<String> createRecord({
    required String patientId,
    required String doctorId,
    required String testType,
    required DateTime sampleDate,
    required DateTime resultDate,
    required String testDetails,
    required String results,
    required String conductedBy,
    required List<String> attachmentUrls,
    required String notes,
    String? actorUserId,
  }) async {
    final body = <String, dynamic>{
      'patient_id': patientId,
      'doctor_id': doctorId,
      'lab_tests': [
        {
          'test_type': testType,
          'sample_date': sampleDate.toIso8601String(),
          'result_date': resultDate.toIso8601String(),
          'test_details': testDetails,
          'results': results,
          'conducted_by': conductedBy,
          'attachment_urls': attachmentUrls,
          'status': 'Completed',
        }
      ],
      'clinical_summary': {
        'notes': notes,
      },
    };

    final res = await _api.post('/health-records', body);
    if (res is Map && res['record_id'] != null) {
      return res['record_id'].toString();
    }
    throw Exception('Failed to create medical record');
  }

  Future<List<Map<String, dynamic>>> getPatientRecords(String patientId) async {
    try {
      final res = await _api.get('/health-records', queryParams: {
        'patient_id': patientId,
        'type': 'lab',
      });
      if (res is List) return res.cast<Map<String, dynamic>>();
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<void> verifyRecord({
    required String recordId,
    required String staffId,
    required bool approved,
  }) async {
    await _api.put('/health-records/$recordId', {
      'clinical_summary': {
        'notes': 'Verified by Staff: $staffId on ${DateTime.now().toIso8601String()}',
      }
    });
  }
}
