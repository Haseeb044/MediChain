import 'ApiService.dart';

class AuthService {
  static Future<Map<String, dynamic>> register({
    required String email,
    required String password,
    required String fullName,
    required String phoneNumber,
    required String role,
  }) async {
    final res = await ApiService.instance.post('/auth/register', {
      'email': email,
      'password': password,
      'full_name': fullName,
      'phone_number': phoneNumber,
      'role': role,
    });

    if (res is Map && res.containsKey('error')) {
      throw Exception(res['error']);
    }
    return res is Map ? Map<String, dynamic>.from(res) : {'message': 'Registration successful'};
  }

  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
    String? role,
  }) async {
    final body = <String, dynamic>{
      'email': email,
      'password': password,
    };
    if (role != null) body['role'] = role;

    final res = await ApiService.instance.post('/auth/login', body);

    if (res is Map) {
      if (res.containsKey('error')) {
        throw Exception(res['error']);
      }
      if (res['token'] != null && res['user'] != null) {
        ApiService.instance.saveAuth(res['token'], res['user']);
      }
      return res as Map<String, dynamic>;
    }
    throw Exception('Invalid response from server');
  }

  static Future<Map<String, dynamic>> setupAdmin({
    required String email,
    required String password,
    required String fullName,
    String? phoneNumber,
  }) async {
    final res = await ApiService.instance.post('/auth/setup-admin', {
      'email': email,
      'password': password,
      'full_name': fullName,
      'phone_number': phoneNumber ?? '',
    });

    if (res is Map && res.containsKey('error')) {
      throw Exception(res['error']);
    }
    return res is Map ? res as Map<String, dynamic> : {'message': 'Admin created'};
  }

  static Future<void> logout() async {
    ApiService.instance.clearAuth();
  }

  static Future<Map<String, dynamic>> getProfile() async {
    final res = await ApiService.instance.get('/auth/me');
    if (res is Map && res.containsKey('error')) {
      throw Exception(res['error']);
    }
    return res is Map ? res as Map<String, dynamic> : {};
  }
}
