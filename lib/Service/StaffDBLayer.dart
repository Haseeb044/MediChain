import 'ApiService.dart';

class StaffDBLayer {
  final ApiService _api = ApiService.instance;

  Future<List<Map<String, dynamic>>> fetchAllStaff() async {
    try {
      final res = await _api.get('/staff');
      if (res is List) {
        return res.cast<Map<String, dynamic>>();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> fetchStaffByHospital(String hospitalId) async {
    try {
      final res = await _api.get('/staff', queryParams: {'hospital_id': hospitalId});
      if (res is List) {
        return res.cast<Map<String, dynamic>>();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<void> createStaff(Map<String, dynamic> data) async {
    await _api.post('/staff', data);
  }

  Future<void> updateStaff(String staffId, Map<String, dynamic> patch) async {
    await _api.put('/staff/$staffId', patch);
  }
}
