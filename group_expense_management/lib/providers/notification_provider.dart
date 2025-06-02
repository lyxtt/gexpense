import 'package:flutter/material.dart';

import '../models/notification_model.dart';
import '../services/secure_storage_service.dart';

class NotificationProvider with ChangeNotifier {
  Map<int, AppNotification> _notificationsMap = {};
  Map<int, AppNotification> get notificationsMap => _notificationsMap;

  List<AppNotification> get notifications {
    final list = _notificationsMap.values.toList();
    list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return list;
  }

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  Future<void> fetchAll() async {
    _isLoading = true;
    notifyListeners();

    try {
      var userId = await SecureStorageService.getKey("user_id");
      if (userId == null) {
        print("User ID không tồn tại");
        return;
      }

      _notificationsMap = await AppNotificationSnapshot.getAll(userId);

      AppNotificationSnapshot.listenGroupChange(
        _notificationsMap,
        onNotify: notifyListeners,
      );
    } catch (e) {
      print("Lỗi khi tải thông báo : $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
