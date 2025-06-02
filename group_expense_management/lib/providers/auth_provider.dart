import 'dart:convert';
import 'dart:io';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:mime/mime.dart';
import 'package:http_parser/http_parser.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/api_response.dart';
import '../models/user_model.dart';
import '../services/secure_storage_service.dart';
import 'signalr_client.dart';

class AuthProvider with ChangeNotifier {
  final String _baseUrl = "http://14.225.254.125:5021/api/accounts";
  // final String _baseUrl = "http://192.168.1.10:5021/api/accounts";

  final String _tokenKey = "auth_token";
  final String _userKey = "user";
  final String _userIdKey = "user_id";

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _message;
  String? get message => _message;

  bool _isAuthenticated = false;
  bool get isAuthenticated => _isAuthenticated;

  UserModel? _currentUser;
  UserModel? get currentUser => _currentUser;

  // ========================= REGISTER =========================
  Future<bool> register({
    required String email,
    required String username,
    required String password,
    required String confirmPassword,
    required File? avatar,
  }) async {
    _setLoading(true);

    final url = Uri.parse("$_baseUrl/register");
    String? deviceToken = await FirebaseMessaging.instance.getToken();
    final request = http.MultipartRequest("POST", url)
      ..fields['email'] = email
      ..fields['username'] = username
      ..fields['password'] = password
      ..fields['confirmPassword'] = confirmPassword
      ..fields['deviceToken'] = deviceToken ?? '';

    if (avatar != null) {
      request.files.add(await http.MultipartFile.fromPath('avatar', avatar.path, contentType: MediaType.parse(lookupMimeType(avatar.path) ?? 'application/octet-stream')));
    }

    try {
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      final responseJson = json.decode(response.body);

      final apiResponse = ApiResponse<String>.fromJson(
        responseJson,
            (data) => data.toString(),
      );

      if (apiResponse.isSuccess && apiResponse.data != null) {
        await SecureStorageService.saveKey(_tokenKey, apiResponse.data!);
        _isAuthenticated = true;
        await fetchLoggedInUser();
        _setLoading(false);
        return true;
      } else {
        _setMessage(apiResponse.message ?? apiResponse.error ?? "Đăng ký thất bại");
        return false;
      }
    } catch (e) {
      _setMessage("Lỗi: $e");
      return false;
    }
  }

  Future<bool> verifyEmail(String email, String otp) async {
    final uri = Uri.parse('$_baseUrl/verify');

    final request = http.MultipartRequest('POST', uri);
    request.fields['email'] = email;
    request.fields['otp'] = otp;

    final response = await request.send();
    final responseBody = await response.stream.bytesToString();
    final body = jsonDecode(responseBody);
    final apiResponse = ApiResponse<String>.fromJson(
      body, (data) => data.toString(),
    );
    if (apiResponse.isSuccess) {
      _setMessage(apiResponse.message ?? apiResponse.error ?? "Email verified successfully");
      return true;
    } else {
      _setMessage(apiResponse.error ?? "Verify email fail");
      return false;
    }
  }
  // ========================= LOGIN =========================
  Future<bool> login(String email, String password) async {
    _setLoading(true);
    print("$_baseUrl/login");
    try {
      final response = await http.post(
        Uri.parse("$_baseUrl/login"),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );
      final body = jsonDecode(response.body);

      print(response.body);

      if (body['isSuccess'] == true && body['data'] != null) {

        final loggedData = body['data'];
        final token = loggedData['token'];
        final userId = loggedData['id'];
        _currentUser = UserModel.fromJson(body['data']);
        await SecureStorageService.saveKey(_userKey, jsonEncode(body['data']));
        await Future.wait([
          SecureStorageService.saveKey(_tokenKey, token),
          SecureStorageService.saveKey(_userIdKey, userId),
          _updateDeviceToken(userId),
        ]);

        _isAuthenticated = true;
        _setLoading(false);
        return true;
      } else {
        print("login successfully");
        _setMessage(body['message'] ?? "Đăng nhập thất bại");
        return false;
      }
    } catch (e) {

      print(e);
      _setMessage("Lỗi: $e");
      return false;
    }
  }

  // ========================= LOGOUT =========================
  Future<void> logout() async {
    await SecureStorageService.deleteKey(_tokenKey);
    await SecureStorageService.deleteKey(_userKey);
    _isAuthenticated = false;
    _currentUser = null;
    notifyListeners();
  }


  // ========================= UPDATE ACCOUNT =========================
  static Future<bool> updateAccount({
    String? userName,
    String? status,
    String? deviceToken,
    File? avatarFile
  }) async {
    final uri = Uri.parse('http://14.225.254.125:5021/api/accounts/me');
    final token = await SecureStorageService.getKey("auth_token");
    final request = http.MultipartRequest('PUT', uri)
      ..headers['Authorization'] = 'Bearer $token'
      ..headers['Accept'] = 'application/json';

    if (userName != null) request.fields['userName'] = userName;
    if (status != null) request.fields['status'] = status;
    if (deviceToken != null) request.fields['deviceToken'] = deviceToken;

    if (avatarFile != null) {
      final multipartFile = await http.MultipartFile.fromPath(
        'avatar',
        avatarFile.path,
        contentType: MediaType.parse(lookupMimeType(avatarFile.path) ?? 'application/octet-stream')
      );
      request.files.add(multipartFile);
    }

    try {
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      print(response.body);
      final body = jsonDecode(response.body);
      final apiResponse = ApiResponse<String>.fromJson(
        body, (data) => data.toString(),
      );
      if (apiResponse.isSuccess) {
        print("Updated account successfully");
        return true;
      } else {
        print("Failed to update: ${response.body}");
        return false;
      }
    } catch (e) {
      print("Exception during updateAccount: $e");
      return false;
    }
  }
  Future<bool> forgotPassword(String email) async {
    final token = await SecureStorageService.getKey(_tokenKey);
    final uri = Uri.parse('$_baseUrl/forgot-password');
    final request = http.MultipartRequest('POST', uri)
      ..fields['email'] = email;

    try {
      final response = await request.send();
      final responseBody = await response.stream.bytesToString();
      final result = jsonDecode(responseBody);
      var apiResponse = ApiResponse.fromJson(result, (data) => data.toString());
      if (apiResponse.isSuccess) {
        return true;
      } else {
        return false;
      }
    } catch (e) {
      print("Lỗi kết nối: $e");
      return false;
    }
  }
  Future<bool> resetPassword(String newPassword) async {
    final token = await SecureStorageService.getKey(_tokenKey);
    final uri = Uri.parse('$_baseUrl/reset-password');
    final userLoggedIn = await getCurrentLoggedInUser();
    final request = http.MultipartRequest('POST', uri)
      ..headers['Authorization'] = 'Bearer $token'
      ..fields['email'] = userLoggedIn!.email
      ..fields['newPassword'] = newPassword;

    try {
      final response = await request.send();
      final responseBody = await response.stream.bytesToString();
      final result = jsonDecode(responseBody);
      var apiResponse = ApiResponse.fromJson(result, (data) => data.toString());
      if (apiResponse.isSuccess) {
        return true;
      } else {
        return false;
      }
    } catch (e) {
      print("Lỗi kết nối: $e");
      return false;
    }
  }
  Future<bool> deleteUser() async {

    final token = await SecureStorageService.getKey(_tokenKey);
    final userId = await SecureStorageService.getKey(_userIdKey);
    final response = await http.delete(
      Uri.parse('$_baseUrl/$userId'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );
    try {
      var apiResponse = ApiResponse.fromJson(jsonDecode(response.body), (data) => data.toString());
      if (apiResponse.isSuccess) {
        return true;
      } else {
        return false;
      }
    } catch (e) {
      print("Lỗi kết nối: $e");
      return false;
    }
  }

  // ========================= FETCH USER =========================

  Future<void> _updateDeviceToken(String userId) async {
    String? deviceToken = await FirebaseMessaging.instance.getToken();
    await Supabase.instance.client
        .from('AspNetUsers')
        .update({
      'deviceToken': deviceToken,
      'updatedAt': DateTime.now().toIso8601String(),
    }).eq('id', userId);
  }

  Future<void> fetchLoggedInUser() async {
    final token = await SecureStorageService.getKey(_tokenKey);
    if (token == null) return;

    final response = await http.post(
      Uri.parse("$_baseUrl/me"),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final userJson = data['data'];
      print(userJson);
      _currentUser = UserModel.fromJson(userJson);
      await SecureStorageService.saveKey(_userKey, jsonEncode(userJson));
    } else {
      _setMessage("Không thể lấy thông tin người dùng");
    }
  }

  // ========================= LẤY USER TỪ CACHE =========================
  Future<UserModel?> getCurrentLoggedInUser() async {
    if (_currentUser != null) return _currentUser;

    final userString = await SecureStorageService.getKey(_userKey);
    if (userString != null) {
      _currentUser = UserModel.fromJson(jsonDecode(userString));
    }
    return _currentUser;
  }

  // ========================= PRIVATE HELPERS =========================
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setMessage(String message) {
    _message = message;
    _isLoading = false;
    notifyListeners();
  }
}
