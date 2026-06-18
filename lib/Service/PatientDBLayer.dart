import '../Model_Classes/patient.dart';
import 'ApiService.dart';

class PatientDBLayer {
  final ApiService _api = ApiService.instance;

  Future<List<Patient>> fetchAllPatients() async {
    try {
      final res = await _api.get('/patients');
      if (res is List) {
        return res.map((e) => Patient.fromJson(e as Map<String, dynamic>)).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<void> createPatient(Map<String, dynamic> patient) async {
    await _api.post('/patients', patient);
  }

  Future<void> updatePatient(String patientId, Map<String, dynamic> patch) async {
    await _api.put('/patients/$patientId', patch);
  }

  Future<void> deletePatient(String patientId) async {
    await _api.delete('/patients/$patientId');
  }
}
