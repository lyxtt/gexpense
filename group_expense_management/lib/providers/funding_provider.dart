import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:group_expense_management/models/fund_contribution_model.dart';
import 'package:http/http.dart' as http;
import 'package:mime/mime.dart';
import 'package:http_parser/http_parser.dart';
import 'package:group_expense_management/providers/auth_provider.dart';
import 'package:group_expense_management/providers/signalr_client.dart';
import 'package:group_expense_management/services/secure_storage_service.dart';

import '../models/api_response.dart';
import '../models/funding_model.dart';
import '../models/group_member_model.dart';

class FundingProvider extends ChangeNotifier{
  final AuthProvider _authProvider;

  final String _baseUrl = 'http://14.225.254.125:5021/api';
  // final String _baseUrl = 'http://192.168.1.10:5021/api';
  final String _tokenKey = "auth_token";
  bool _isLoading = false;
  String _message = "";
  List<Funding> _fundingList = [];
  Map<int, Funding> _fundingMap = {};
  Map<int, List<GroupMember>> _unpaidMembers = {};

  List<Funding> get fundingList => _fundingList;
  Map<int, List<GroupMember>> get unpaidMembers => _unpaidMembers;
  bool get isLoading => _isLoading;
  String get message => _message;

  FundingProvider(this._authProvider);
  Future<void> fetchUnpaidMembers(int groupId, int fundingId) async {
    try {
      final token = await SecureStorageService.getKey(_tokenKey);

      final response = await http.get(
        Uri.parse("$_baseUrl/groups/$groupId/fundings/$fundingId/unpaid-members"),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final body = json.decode(response.body);
        final responseApi = ApiResponse<List<GroupMember>>.fromJson(
          body,
              (data) => (data as List).map((e) => GroupMember.fromJson(e)).toList(),
        );

        if (responseApi.isSuccess && responseApi.data != null) {
          _unpaidMembers[fundingId] = responseApi.data!;
          notifyListeners();
        } else {
          throw Exception("API error: ${responseApi.error}");
        }
      } else {
        throw Exception("HTTP error: ${response.statusCode}");
      }
    } catch (e) {
      print("Lỗi khi lấy unpaid members: $e");
      _unpaidMembers[fundingId] = [];
      notifyListeners();
    }
  }

  Future<void> createFunding(int groupId, Funding funding) async{
    try{
      final token = await SecureStorageService.getKey(_tokenKey);
      final uri = Uri.parse("$_baseUrl/groups/$groupId/fundings");
      final response = await http.post(
        uri,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json'
        },
        body: jsonEncode(funding.toJson()),
      );
      final body = jsonDecode(response.body);
      print(body);
      final apiResponse = ApiResponse<String>.fromJson(
        body, (data) => data.toString(),
      );
      if (apiResponse.isSuccess && apiResponse.data != null) {
        _message = apiResponse.message!;
        notifyListeners();
      } else {
        _message = apiResponse.error ?? "Fail to call for fund";
        notifyListeners();
      }
    }catch(e){
      print("Error in createFunding: $e");
      _message = "Error occurred while calling for fund.";
      notifyListeners();
    }
  }
  Future<void> updateFunding(int groupId, Funding funding) async {
    try {
      final token = await SecureStorageService.getKey(_tokenKey);
      final uri = Uri.parse("$_baseUrl/groups/$groupId/fundings/${funding.id}");
      final response = await http.put(
        uri,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(funding.toJson()),
      );

      final body = jsonDecode(response.body);
      print("Update response: $body");

      final apiResponse = ApiResponse<String>.fromJson(
        body,
            (data) => data.toString(),
      );

      if (apiResponse.isSuccess && apiResponse.data != null) {
        _message = apiResponse.message ?? "Fund's information updated successfully";
      } else {
        _message = apiResponse.error ?? "Failed to update funding";
      }
    } catch (e) {
      print("Error in updateFunding: $e");
      _message = "Error occurred while updating fund.";
    }

    notifyListeners();
  }
  Future<void> addContributions(
      int groupId,
      int fundingId,
      FundContribution fundContribution,
      List<GroupMember> members,
      File? transactionImg,
      ) async {
    try {
      final token = await SecureStorageService.getKey(_tokenKey);
      final uri = Uri.parse("$_baseUrl/groups/$groupId/fundings/$fundingId/contributions");
      print("$_baseUrl/groups/$groupId/fundings/$fundingId/contributions");
      final request = http.MultipartRequest('POST', uri)
        ..headers['Authorization'] = 'Bearer $token';

      request.fields['title'] = fundContribution.title ?? '';
      request.fields['description'] = fundContribution.description ?? '';
      request.fields['amount'] = fundContribution.amount.toString();
      request.fields['contributionDate'] = fundContribution.contributionDate?.toUtc().toIso8601String() ?? '';
      request.fields['userIds'] = jsonEncode(members.map((e) => e.userId).toList());

      if (transactionImg != null) {
        final imageBytes = await transactionImg.readAsBytes();
        final multipartFile = http.MultipartFile.fromBytes(
          'transactionImg',
          imageBytes,
          filename: transactionImg.path.split('/').last,
          contentType: MediaType.parse(lookupMimeType(transactionImg.path) ?? 'application/octet-stream')
        );
        request.files.add(multipartFile);
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final body = jsonDecode(response.body);
        final apiResponse = ApiResponse<String>.fromJson(body, (data) => data.toString());

        if (apiResponse.isSuccess && apiResponse.data != null) {
          _message = apiResponse.message ?? "Contribute successfully!";
        } else {
          _message = apiResponse.error ?? "Failed to contribute to fund.";
        }
      } else {
        print( "${response.body}");
        _message = "Server returned error: ${response.statusCode}";

      }

      notifyListeners();
    } catch (e) {
      print("Error in addContributions: $e");
      _message = "Error occurred while submitting contribution.";
      notifyListeners();
    }
  }

}
