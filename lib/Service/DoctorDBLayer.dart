import '../Model_Classes/doctor.dart';
import 'ApiService.dart';

class DoctorDBLayer {
  final ApiService _api = ApiService.instance;

  Future<List<Doctor>> fetchDoctorsByHospital(String hospitalId) async {
    try {
      final res = await _api.get('/doctors', queryParams: {'hospital_id': hospitalId});
      if (res is List) {
        return res.map((doc) => Doctor.fromJson(doc as Map<String, dynamic>)).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<List<Doctor>> fetchAllDoctors() async {
    try {
      final res = await _api.get('/doctors');
      if (res is List) {
        final list = res.map((doc) => Doctor.fromJson(doc as Map<String, dynamic>)).toList();
        list.sort((a, b) => b.experienceYears.compareTo(a.experienceYears));
        return list;
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<List<Doctor>> fetchDoctorsPaged({
    String? hospitalId,
    String? search,
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      final params = <String, String>{
        'limit': limit.toString(),
        'offset': offset.toString(),
      };
      if (hospitalId != null && hospitalId.isNotEmpty) params['hospital_id'] = hospitalId;
      if (search != null && search.trim().isNotEmpty) params['search'] = search.trim();

      final res = await _api.get('/doctors', queryParams: params);
      if (res is List) {
        final list = res.map((doc) => Doctor.fromJson(doc as Map<String, dynamic>)).toList();
        list.sort((a, b) => b.experienceYears.compareTo(a.experienceYears));
        return list;
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<Doctor?> fetchDoctorById(String doctorId) async {
    try {
      final res = await _api.get('/doctors/$doctorId');
      if (res is Map) {
        return Doctor.fromJson(res as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      return null;
    }
  }
}
