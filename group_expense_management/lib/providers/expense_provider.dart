import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:group_expense_management/providers/signalr_client.dart';
import 'package:signalr_netcore/hub_connection.dart';

import '../models/api_response.dart';
import '../models/category_model.dart';
import '../models/expense_model.dart';
import '../services/secure_storage_service.dart';
import 'auth_provider.dart';

class ExpenseProvider extends ChangeNotifier {
  final AuthProvider _authProvider;

  final String _baseUrl = "http://14.225.254.125:5021/api";
  // final String _baseUrl = "http://192.168.1.10:5021/api";
  final String _tokenKey = "auth_token";
  List<IncomeExpense> _expenses = [];
  List<Category> _categories = [];
  bool _isLoading = false;
  String _message = "";
  bool get isLoading => _isLoading;
  List<IncomeExpense> get expenses => _expenses;
  List<Category> get categories => _categories;
  String get message => _message;

  ExpenseProvider(this._authProvider) {
    _init();
  }

  Future<void> _init() async {
  }


  Future<void> fetchExpensesByGroupId(int groupId) async {
    _isLoading = true;
    try {
      final token = await SecureStorageService.getKey(_tokenKey);
      final response = await http.get(
        Uri.parse("$_baseUrl/groups/$groupId/expenses"),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );
      if (response.statusCode == 200) {
        final body = json.decode(response.body);
        final data = body['data'] as List;
        print(data);
        _expenses = data.map((e) => IncomeExpense.fromJson(e)).toList();
        notifyListeners();
      } else {
        print("Lỗi fetch expenses: ${response.statusCode}");
      }
    } catch (e) {
      print("Lỗi khi lấy expense: $e");
    } finally {
      _isLoading = false;
    };
  }
  Future<void> createExpense(int groupId, IncomeExpense dto, File? billImg) async {
    try {
      final token = await SecureStorageService.getKey(_tokenKey);

      var uri = Uri.parse("$_baseUrl/groups/$groupId/expenses");
      var request = http.MultipartRequest('POST', uri)
          ..headers['Authorization'] = 'Bearer $token'
          ..fields['groupId'] = groupId.toString()
          ..fields['title'] = dto.title
          ..fields['amount'] = dto.amount.toString()
          ..fields['type'] = dto.type ?? "expense"
          ..fields['status'] = dto.status ?? "unpaid"
          ..fields['memberId'] = dto.memberId.toString()
          ..fields['userId'] = dto.userId.toString()
          ..fields['spentAt'] = dto.spentAt!.toUtc().toIso8601String()
          ..fields['categoryId'] = dto.categoryId.toString();
      if (billImg != null) {
        request.files.add(await http.MultipartFile.fromPath('billImg',  billImg.path));
      }

      var response = await request.send();

      var responseString = await response.stream.bytesToString();
      final responseJson = jsonDecode(responseString);
      print(responseJson);
      if (response.statusCode == 200) {

        final apiResponse = ApiResponse<String>.fromJson(
          responseJson,
              (data) => data.toString(),
        );

        if (apiResponse.isSuccess) {
          print("Expense created successfully: ${apiResponse.data}");
          _message = "Expense created successfully";
          notifyListeners();
        } else {
          _message = "Failed to create expense: ${apiResponse.error}";
          notifyListeners();
        }
      } else {
        _message = "Failed to create expense. Status Code: ${response.statusCode}";
        notifyListeners();
      }

    } catch (e) {
      print("Error in createExpense: $e");
      _message = "Error occurred while creating expense.";
      notifyListeners();
    }
  }
  Future<void> updateExpense(int groupId, IncomeExpense dto, File? billImg) async {
    try {
      final token = await SecureStorageService.getKey(_tokenKey);

      // Tạo một multipart request
      var uri = Uri.parse("$_baseUrl/groups/$groupId/expenses/${dto.id}");
      var request = http.MultipartRequest('PUT', uri)
        ..headers['Authorization'] = 'Bearer $token'
        ..fields['groupId'] = groupId.toString()
        ..fields['title'] = dto.title
        ..fields['amount'] = dto.amount.toString()
        ..fields['type'] = dto.type ?? "expense"
        ..fields['status'] = dto.status ?? "unpaid"
        ..fields['memberId'] = dto.memberId.toString()
        ..fields['userId'] = dto.userId.toString()
        ..fields['spentAt'] = dto.spentAt!.toUtc().toIso8601String()
        ..fields['categoryId'] = dto.categoryId.toString();
      // Nếu có tệp hình ảnh, thêm vào request
      if (billImg != null) {
        request.files.add(await http.MultipartFile.fromPath('newBillImg',  billImg.path));
      }

      var response = await request.send();

      if (response.statusCode == 200) {
        var responseString = await response.stream.bytesToString();
        final responseJson = jsonDecode(responseString);

        final apiResponse = ApiResponse<String>.fromJson(
          responseJson,
              (data) => data.toString(),
        );

        if (apiResponse.isSuccess) {
          print("Expense created successfully: ${apiResponse.data}");
          _message = "Expense created successfully";
          notifyListeners();
        } else {
          _message = "Failed to create expense: ${apiResponse.error}";
          notifyListeners();
        }
      } else {
        _message = "Failed to create expense. Status Code: ${response.statusCode}";
        notifyListeners();
      }

    } catch (e) {
      print("Error in createExpense: $e");
      _message = "Error occurred while creating expense.";
      notifyListeners();
    }
  }
  Future<void> deleteExpense(int groupId, int expenseId) async {
    print(groupId);
    print(expenseId);
    try {
      final token = await SecureStorageService.getKey(_tokenKey);
      final response = await http.delete(
        Uri.parse("$_baseUrl/groups/$groupId/expenses/$expenseId"),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );
      if (response.statusCode == 200 || response.statusCode == 204) {
        print("Xoa expense thành công, chờ SignalR cập nhật...");
      } else {
        print("Lỗi xoa: ${response.statusCode}");
      }
    } catch (e) {
      print("Lỗi xoa: $e");
    }
  }
  Future<void> repayFundToExpense(int groupId, List<int> expenseIds) async {
    try {
      final token = await SecureStorageService.getKey(_tokenKey);
      print(expenseIds);
      final response = await http.put(
        Uri.parse("$_baseUrl/groups/$groupId/repay-expenses"),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(expenseIds),
      );
      print(token);
      print(response.body);
      final responseJson = jsonDecode(response.body);

      final apiResponse = ApiResponse<String>.fromJson(
        responseJson,
            (data) => data.toString(),
      );
      if (apiResponse.isSuccess) {
        _message = apiResponse.data ?? "Da thanh toan tien tu quy nhom cho thanh vien";
      } else {
        _message = apiResponse.data ?? "Khong the thanh toan tien tu quy nhom cho thanh vien";
        print("Lỗi api: ${response.statusCode}");
      }
    } catch (e) {
      print("Lỗi server: $e");
    }
  }
  Future<void> fetchCategories(int groupId) async {
    try {
      final token = await SecureStorageService.getKey(_tokenKey);
      final response = await http.get(
        Uri.parse("$_baseUrl/groups/$groupId/categories"),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );
      if (response.statusCode == 200) {
        final body = json.decode(response.body);
        final data = body['data'] as List;
        _categories = data.map((e) => Category.fromJson(e)).toList();
        notifyListeners();
      } else {
        print("Lỗi fetch categories: ${response.statusCode}");
      }
    } catch (e) {
      print("Lỗi khi lấy categories: $e");
    };
  }
  Future<void> createCategory(int groupId, Category category) async {
    try {
      final token = await SecureStorageService.getKey(_tokenKey);
      final response = await http.post(
        Uri.parse("$_baseUrl/groups/$groupId/categories"),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(category.toJson()),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        print("Tạo category thành công, chờ SignalR cập nhật...");
      } else {
        print("Lỗi tạo category: ${response.statusCode}");
      }
    } catch (e) {
      print("Lỗi tạo category: $e");
    }
  }
}
