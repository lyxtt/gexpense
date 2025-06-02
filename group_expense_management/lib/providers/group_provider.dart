import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:group_expense_management/models/category_model.dart';
import 'package:group_expense_management/models/expense_model.dart';
import 'package:group_expense_management/models/fund_contribution_model.dart';
import 'package:group_expense_management/models/funding_model.dart';
import 'package:group_expense_management/providers/funding_provider.dart';
import 'package:http/http.dart' as http;
import 'package:mime/mime.dart';
import 'package:http_parser/http_parser.dart';
import '../models/api_response.dart';
import '../models/group_member_model.dart';
import '../models/group_model.dart';
import '../models/user_model.dart';
import '../services/secure_storage_service.dart';
import 'auth_provider.dart';

class GroupProvider extends ChangeNotifier {
  final String _baseUrl = "http://14.225.254.125:5021/api";
  // final String _baseUrl = "http://192.168.1.10:5021/api";
  final String _tokenKey = "auth_token";
  final String _userIdKey = "user_id";
  final FundingProvider _fundingProvider;


  Map<int, Group> _groups = {};
  Map<String, UserModel> _allUsersMap = {};

  Map<int, List<GroupMember>> _allMembers = {};
  bool _isLoading = false;
  String _message = "";
  String get message => _message;
  Map<int, Group> get groups => _groups;
  List<Group> get groupsList => _groups.values.toList();
  Map<String, UserModel> get allUsersMap => _allUsersMap;
  List<UserModel> get allUsers => _allUsersMap.values.toList();

  Map<int, List<GroupMember>> get allMembers => _allMembers;
  bool get isLoading => _isLoading;

  GroupProvider(this._fundingProvider) {
  }

  Future<void> initialize() async {
    await fetchAllGroups();
    await fetchAllUsers();
    final userId = await SecureStorageService.getKey(_userIdKey);
    GroupSnapshot.listenGroupChange(_groups, userId!, notifyListeners: () {
      print("group change");
      notifyListeners();
    });
    GroupMemberSnapshot.listenGroupMembersChange(_groups, notifyListeners: () {
      print("members change");
      notifyListeners();
    });
    CategorySnapshot.listenChange(_groups, notifyListeners: () {
      print("category change");
      notifyListeners();
    });
    IncomeExpenseSnapshot.listenChange(_groups, notifyListeners: () {
      print("income expense change");
      notifyListeners();
    });
    FundingSnapshot.listenChange(_groups, notifyListeners: () {
      print("funding change");
      notifyListeners();
    });
    FundContributionSnapshot.listenChange(_groups, notifyListeners: () {
      print("fundcontributions changed");
      notifyListeners();
    });

  }

  Future<void> fetchAllGroups() async {
    _isLoading = true;
    try {
      var userId = await SecureStorageService.getKey(_userIdKey);
      _groups = await GroupSnapshot.getAll(userId!);
    } catch (e) {
      print("Lỗi khi tải nhóm từ API: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  Future<void> fetchAllUsers() async {
    try {
      _allUsersMap = await UserSnapshot.getAll();
      notifyListeners();
      print("this is all user get from group provider");
      await UserSnapshot.listenChange(_allUsersMap, notifyListeners: (){ notifyListeners(); });
    } catch (e) {
      print("Exception while fetching users: $e");
    }
  }
  Future<void> fetchAllCategories(int groupId) async {
    _isLoading = true;
    try {
      _groups[groupId]!.categories = await CategorySnapshot.getAllToList(groupId);
    } catch (e) {
      print("Lỗi khi tải category từ API: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  Future<List<UserModel>> fetchAllUsersNotInGroup(int groupId) async {
    try {
      final memberIds = _groups[groupId]!.memberInGroup.map((member) => member.userId).toSet();
      final filteredUsers = <UserModel>[];
      for (final user in _allUsersMap.values) {
        if (!memberIds.contains(user.id)) {
          filteredUsers.add(user);
        }
      }
      return filteredUsers;
    } catch (e) {
      print("Exception while fetching users: $e");
      return [];
    }
  }

  Future<void> createGroup({
    required String name,
    String? link,
    double? budget,
    double? threshold,
    File? avatarFile,
    required List<GroupMember> members
  }) async {
    try {
      final token = await SecureStorageService.getKey(_tokenKey);
      final membersJson = members.map((m) => m.toJson()).toList();
      final request = http.MultipartRequest("POST", Uri.parse("$_baseUrl/groups"))
        ..headers['Authorization'] = 'Bearer $token'
        ..fields['name'] = name
        ..fields['link'] = link ?? ""
        ..fields['budgetAmount'] = budget.toString()
        ..fields['alertThreshold'] = threshold.toString()
        ..fields['membersJson'] = jsonEncode(membersJson);
      if (avatarFile != null) {
        request.files.add(await http.MultipartFile.fromPath('avatar', avatarFile.path, contentType: MediaType.parse(lookupMimeType(avatarFile.path) ?? 'application/octet-stream')));
      }

      final responseStream = await request.send();
      final responseString = await responseStream.stream.bytesToString();
      final responseJson = json.decode(responseString);

      final apiResponse = ApiResponse<String>.fromJson(
        responseJson,
            (data) => data.toString(),
      );
      if (apiResponse.isSuccess) {
        print("Group created successfully: ${apiResponse.data}");
        _message = "Group created successfully";
        notifyListeners();
      }

    } catch (e) {
      print("Lỗi trong createGroup: $e");
      _message = "Error occur when create group";
      notifyListeners();
    }
  }

  Future<void> updateGroup(Group updatedGroup, File? avatarFile) async {
    try {
      final uri = Uri.parse("$_baseUrl/groups/${updatedGroup.id}");
      final token = await SecureStorageService.getKey(_tokenKey);

      final request = http.MultipartRequest("PUT", uri)
        ..headers['Authorization'] = 'Bearer $token'
        ..headers['Content-Type'] = 'multipart/form-data'
        ..fields['groupDto'] = jsonEncode(updatedGroup.toJson());

      if (avatarFile != null) {
        request.files.add(await http.MultipartFile.fromPath('newAvatar', avatarFile.path, contentType: MediaType.parse(lookupMimeType(avatarFile.path) ?? 'application/octet-stream'),));
      }

      final responseStream = await request.send();
      final responseString = await responseStream.stream.bytesToString();
      final responseJson = json.decode(responseString);
      final apiResponse = ApiResponse<String>.fromJson(
        responseJson,
            (data) => data.toString(),
      );
      if (apiResponse.isSuccess) {
        print("Gửi cập nhật nhóm thành công. Chờ SignalR phản hồi...");
        _message = "Group updated successfully";
        notifyListeners();
      } else {
        print("Lỗi cập nhật nhóm: ${apiResponse.error}");
        _message = "Error occur when update group";
        notifyListeners();
      }
    } catch (e) {
      _message = "Error occur when update group";
      print("Lỗi khi cập nhật nhóm: $e");
      notifyListeners();
    }
  }
  Future<bool> addMember(int groupId, String id, String role) async {
    try {
      final token = await SecureStorageService.getKey(_tokenKey);
      final response = await http.post(
        Uri.parse('$_baseUrl/groups/$groupId/members'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization' : 'Bearer $token'
        },
        body: jsonEncode({'userId': id, 'role': role}),
      );

      final responseJson = json.decode(response.body);
      print("da them thanh vien");
      print(responseJson);

      final apiResponse = ApiResponse<String>.fromJson(
        responseJson,
            (data) => data.toString(),
      );

      if (apiResponse.isSuccess) {
        return true;
      } else {
        return false;
      }
    } catch (e) {
      print("Lỗi khi thêm member: $e");
    }
    return false;
  }
  Future<bool> joinGroupByCode(String groupCode) async {
    final token = await SecureStorageService.getKey(_tokenKey);
    final url = Uri.parse('$_baseUrl/accounts/join-by-code');

    final response = await http.post(
      url,
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(groupCode)
    );
    final apiResponse = ApiResponse.fromJson(jsonDecode(response.body), (json) => json.toString());
    if (apiResponse.isSuccess) {
      return true;
    } else {
      print('Error leaving group: ${response.body}');
      return false;
    }
  }
  Future<bool> leaveGroupApi(int groupId) async {
    final token = await SecureStorageService.getKey(_tokenKey);
    final userId = await SecureStorageService.getKey('user_id');

    final url = Uri.parse('$_baseUrl/groups/$groupId/members/$userId/leave');

    final response = await http.put(
      url,
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );
    final apiResponse = ApiResponse.fromJson(jsonDecode(response.body), (json) => json.toString());
    if (apiResponse.isSuccess) {
      return true;
    } else {
      print('Error leaving group: ${response.body}');
      return false;
    }
  }
  Future<bool> removeMember({
    required int groupId,
    required String userId,
  }) async {
    final url = Uri.parse('$_baseUrl/groups/$groupId/members/$userId');
    final token = await SecureStorageService.getKey(_tokenKey);
    final response = await http.delete(
      url,
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final responseData = json.decode(response.body);
      return responseData['isSuccess'] == true;
    } else {
      print("Only group host can remove members./Failed to remove member: ${response.body}");
      return false;
    }
  }
  Future<bool> transferHost({
    required int groupId,
    required String userId,
  }) async {
    final token = await SecureStorageService.getKey(_tokenKey);

    final response = await http.put(
      Uri.parse("$_baseUrl/groups/$groupId/members/$userId/transfer-host"),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final apiResponse = ApiResponse<String>.fromJson(
        jsonDecode(response.body),
            (data) => data.toString(),
      );
      return apiResponse.isSuccess;
    } else {
      print('HTTP error: ${response.statusCode}');
      return false;
    }
  }

  Future<void> respondToGroupInvite(int groupId, String action) async {

    final token = await SecureStorageService.getKey(_tokenKey);
    var userId = await SecureStorageService.getKey(_userIdKey);

    final response = await http.put(
      Uri.parse('$_baseUrl/groups/$groupId/members/$userId/respond'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(action), //joined hoac rejected
    );
    print(response.body);
    final responseJson = jsonDecode(response.body);
    final apiResponse = ApiResponse<String>.fromJson(
      responseJson,
          (data) => data.toString(),
    );

    if (apiResponse.isSuccess) {
      print(apiResponse.data);
    } else {
      print(apiResponse.error);
    }
  }

  Future<bool> disbandGroupApi(int groupId) async {
    try {
      final token = await SecureStorageService.getKey(_tokenKey);

      final response = await http.delete(
        Uri.parse('$_baseUrl/groups/$groupId'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );
      final apiResponse = ApiResponse.fromJson(jsonDecode(response.body), (json) => json.toString());
      if (apiResponse.isSuccess) {
        return true;
      } else {
        debugPrint('Error disbanding group: ${apiResponse.error}');
        return false;
      }
    } catch (e) {
      debugPrint('Exception in disbandGroupApi: $e');
      return false;
    }
  }

}
