import 'ApiService.dart';

class VisitDBLayer {
  final ApiService _api = ApiService.instance;

  Future<List<Map<String, dynamic>>> getAllVisits() async {
    try {
      final res = await _api.get('/health-records', queryParams: {'type': 'visit'});
      if (res is List) return res.cast<Map<String, dynamic>>();
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> fetchVisitsForPatient(String patientId) async {
    try {
      final res = await _api.get('/health-records', queryParams: {
        'patient_id': patientId,
        'type': 'visit',
      });
      if (res is List) return res.cast<Map<String, dynamic>>();
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> fetchVisitsForDoctor(String doctorId) async {
    try {
      final res = await _api.get('/health-records', queryParams: {
        'doctor_id': doctorId,
        'type': 'visit',
      });
      if (res is List) return res.cast<Map<String, dynamic>>();
      return [];
    } catch (e) {
      return [];
    }
  }
}
