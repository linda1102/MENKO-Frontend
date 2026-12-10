import 'package:fe_menko/services/api.dart';

class AuthService {
  // Login Admin dan Kasir
  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final response = await ApiService.post(
      '/auth/login',
      {
        'email': email,
        'password': password,
      },
      withToken: false,
    );

    if (response['success'] != true) {
      throw Exception(response['message'] ?? 'Login gagal.');
    }

    final data = response['data'];
    final token = data['token'];

    if (token == null || token.toString().isEmpty) {
      throw Exception('Token login tidak ditemukan.');
    }

    await ApiService.saveToken(token.toString());

    return Map<String, dynamic>.from(data['user']);
  }

  // Mengambil data akun yang sedang login
  static Future<Map<String, dynamic>> getProfile() async {
    final response = await ApiService.get('/auth/me');

    if (response['success'] != true) {
      throw Exception(
        response['message'] ?? 'Gagal mengambil data profil.',
      );
    }

    final user = response['data']['user'];

    return Map<String, dynamic>.from(user);
  }

  // Logout
  static Future<void> logout() async {
    await ApiService.removeToken();
  }
}
