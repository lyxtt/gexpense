import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:mime/mime.dart';
import 'package:http_parser/http_parser.dart';

import '../models/api_response.dart';
import '../models/message_model.dart';
import '../services/secure_storage_service.dart';
import 'signalr_client.dart';

class ChatProvider extends ChangeNotifier {
  final String _baseUrl = "http://14.225.254.125:5021/api";
  // final String _baseUrl = "http://192.168.1.10:5021/api";
  final String _tokenKey = "auth_token";
  final String _userIdKey = "user_id";
  Map<int, Message> _messagesMap = {};
  bool _hasMoreMessages = true;
  bool _isLoadingMore = false;


  Map<int, Message> get messagesMap => _messagesMap;
  List<Message> get messages {
    final list = _messagesMap.values.toList();
    list.sort((a, b) => b.createdAt!.compareTo(a.createdAt!));
    return list;
  }

  bool get hasMoreMessages => _hasMoreMessages;
  bool get isLoadingMore => _isLoadingMore;

  // Callback khi có tin nhắn mới
  Function()? onNewMessage;

  void resetMessages() {
    _messagesMap.clear();
    _isLoadingMore = false;
    _hasMoreMessages = true;
    notifyListeners();
  }

  Future<void> loadMessages(String recipientId, String messageType, {int pageNumber = 1, int pageSize = 30}) async {
    if (_isLoadingMore || !_hasMoreMessages) return;

    _isLoadingMore = true;
    notifyListeners();

    try {
      var userId = await SecureStorageService.getKey(_userIdKey);
      print('Requesting messages... $messageType id : $recipientId');

      if (userId != null) {
        final newMessages = await MessageSnapshot.getAll(
          messageType: messageType,
          currentUserId: userId,
          recipientId: recipientId,
          page: pageNumber,
          pageSize: pageSize,
        );
        newMessages.forEach((id, message) {
          if (!_messagesMap.containsKey(id)) {
            _messagesMap[id] = message;
          }
        });

        MessageSnapshot.listenToMessages(_messagesMap, notifyListeners: () {
          print("message changed");
          notifyListeners();
        });
        MessageLikeSnapshot.listenChanges(_messagesMap, notifyListeners: () {
          print("message likes changed");
          notifyListeners();
        });
        MediaSnapshot.listenChanges(_messagesMap, notifyListeners: () {
          print("media changed");
          notifyListeners();
        });
        if (newMessages.length < pageSize) {
          _hasMoreMessages = false;
        }
      }
    } catch (e) {
      print("Error loading messages: $e");
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

// Gửi tin nhắn mới
  Future<void> sendMessage(Message message, {File? file}) async {

    final token = await SecureStorageService.getKey(_tokenKey);
    final uri = Uri.parse('$_baseUrl/chat/messages');
    final request = http.MultipartRequest('POST', uri)
    ..headers['Authorization'] = 'Bearer $token';
    request.fields['senderId'] = message.senderId;
    request.fields['type'] = message.type ?? 'group';
    request.fields['content'] = message.content ?? '';
    request.fields['directReceiverId'] = message.directReceiverId ?? '';
    request.fields['groupId'] = message.groupId?.toString() ?? '';
    request.fields['parentMessageId'] = message.parentMessageId?.toString() ?? '';

    if (file != null) {
      final multipartFile = await http.MultipartFile.fromPath('file', file.path, contentType: MediaType.parse(lookupMimeType(file.path) ?? 'application/octet-stream'));
      request.files.add(multipartFile);
    }

    final responseStream = await request.send();
    final responseString = await responseStream.stream.bytesToString();
    print("message sent: ${message.content}");
    print("message sent: ${responseString}");
    if (responseString.isEmpty) {
      print("Response is empty, server likely returned 204 No Content.");
      return;
    }
    final responseJson = json.decode(responseString);
    final apiResponse = ApiResponse<String>.fromJson(
      responseJson,
          (data) => data.toString(),
    );
    if(apiResponse.isSuccess){
      print('Message sent successfully: ${apiResponse.data}');
    } else {
      print('Failed to send message:  ${apiResponse.error}');
    }
  }
  Future<bool> likeMessage(int messageId) async {

    final token = await SecureStorageService.getKey(_tokenKey);
    final uri = Uri.parse('$_baseUrl/chat/messages/$messageId/likes');
    final response = await http.post(
      uri,
      headers: {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    });
    final body = jsonDecode(response.body);
    print(response.body);
    final apiResponse = ApiResponse<bool>.fromJson(body, (json) => json as bool);
    if (apiResponse.isSuccess) {
      return apiResponse.data ?? true;
    } else {
      print('Failed to like message: ${response.body}');
      return false;
    }
  }


}
