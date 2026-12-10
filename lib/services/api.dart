
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  // Base URL backend MENKO Production (Vercel)
  static const String baseUrl =
      'https://menko-backend-5l1iwar7g-lindas-projects-e8023284.vercel.app/api/v1';

  static const String _tokenKey = 'token';

  // Menyimpan token login
  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  // Mengambil token login
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  // Menghapus token saat logout
  static Future<void> removeToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  // Membuat headers request
  static Future<Map<String, String>> _headers({
    bool withToken = true,
  }) async {
    final token = withToken ? await getToken() : null;

    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty)
        'Authorization': 'Bearer $token',
    };
  }

  // Menangani response server
  static dynamic _handleResponse(http.Response response) {
    dynamic body;

    try {
      body = jsonDecode(response.body);
    } catch (_) {
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return response.body;
      }

      throw Exception(
        'Respons server bukan JSON (HTTP ${response.statusCode}).',
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }

    String message = 'Terjadi kesalahan pada server.';

    if (body is Map && body['message'] != null) {
      message = body['message'].toString();
    }

    throw Exception(message);
  }

  // GET Request
  static Future<dynamic> get(
    String endpoint, {
    bool withToken = true,
  }) async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl$endpoint'),
            headers: await _headers(withToken: withToken),
          )
          .timeout(const Duration(seconds: 20));

      return _handleResponse(response);
    } on TimeoutException {
      throw Exception('Koneksi timeout. Pastikan backend berjalan.');
    } on SocketException {
      throw Exception(
        'Tidak dapat terhubung ke server. Periksa koneksi dan URL backend.',
      );
    }
  }

  // POST Request
  static Future<dynamic> post(
    String endpoint,
    Map<String, dynamic> data, {
    bool withToken = true,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl$endpoint'),
            headers: await _headers(withToken: withToken),
            body: jsonEncode(data),
          )
          .timeout(const Duration(seconds: 20));

      return _handleResponse(response);
    } on TimeoutException {
      throw Exception('Koneksi timeout. Pastikan backend berjalan.');
    } on SocketException {
      throw Exception(
        'Tidak dapat terhubung ke server. Periksa koneksi dan URL backend.',
      );
    }
  }

  // PUT Request
  static Future<dynamic> put(
    String endpoint,
    Map<String, dynamic> data, {
    bool withToken = true,
  }) async {
    try {
      final response = await http
          .put(
            Uri.parse('$baseUrl$endpoint'),
            headers: await _headers(withToken: withToken),
            body: jsonEncode(data),
          )
          .timeout(const Duration(seconds: 20));

      return _handleResponse(response);
    } on TimeoutException {
      throw Exception('Koneksi timeout. Pastikan backend berjalan.');
    } on SocketException {
      throw Exception(
        'Tidak dapat terhubung ke server. Periksa koneksi dan URL backend.',
      );
    }
  }

  // PATCH Request
  static Future<dynamic> patch(
    String endpoint,
    Map<String, dynamic> data, {
    bool withToken = true,
  }) async {
    try {
      final response = await http
          .patch(
            Uri.parse('$baseUrl$endpoint'),
            headers: await _headers(withToken: withToken),
            body: jsonEncode(data),
          )
          .timeout(const Duration(seconds: 20));

      return _handleResponse(response);
    } on TimeoutException {
      throw Exception('Koneksi timeout. Pastikan backend berjalan.');
    } on SocketException {
      throw Exception(
        'Tidak dapat terhubung ke server. Periksa koneksi dan URL backend.',
      );
    }
  }

  // UPLOAD IMAGE Request
  static Future<dynamic> uploadImage(
    String endpoint,
    File imageFile, {
    bool withToken = true,
  }) async {
    try {
      final token = withToken ? await getToken() : null;

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl$endpoint'),
      );

      request.headers.addAll({
        'Accept': 'application/json',
        if (token != null && token.isNotEmpty)
          'Authorization': 'Bearer $token',
      });

      request.files.add(
        await http.MultipartFile.fromPath('image', imageFile.path),
      );

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 60),
      );

      final response = await http.Response.fromStream(streamedResponse);

      return _handleResponse(response);
    } on TimeoutException {
      throw Exception('Upload foto timeout. Coba lagi.');
    } on SocketException {
      throw Exception('Tidak dapat terhubung ke server. Periksa koneksi.');
    }
  }

  // DELETE Request
  static Future<dynamic> delete(
    String endpoint, {
    bool withToken = true,
  }) async {
    try {
      final response = await http
          .delete(
            Uri.parse('$baseUrl$endpoint'),
            headers: await _headers(withToken: withToken),
          )
          .timeout(const Duration(seconds: 20));

      return _handleResponse(response);
    } on TimeoutException {
      throw Exception('Koneksi timeout. Pastikan backend berjalan.');
    } on SocketException {
      throw Exception(
        'Tidak dapat terhubung ke server. Periksa koneksi dan URL backend.',
      );
    }
  }
}
