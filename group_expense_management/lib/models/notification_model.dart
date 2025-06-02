
import 'package:supabase_flutter/supabase_flutter.dart';

import '../helpers/supabase_helper.dart';

class AppNotification {
  final int id;
  final String userId;
  final String title;
  final String message;
  final String? type;
  final DateTime timestamp;
  final String? data;
  final bool isRead;

  AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.message,
    required this.timestamp,
    this.type,
    this.data,
    required this.isRead
  });
  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'],
      userId: json['userId'] as String,
      title: json['title'] as String,
      message: json['message'] as String,
      timestamp: DateTime.parse(json['createdAt'] as String),
      type: json['type'],
      data: json['data'] != null ? json['data'] as String : null,
      isRead: json['isRead'] as bool,
    );
  }
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'message': message,
      'createdAt': timestamp.toIso8601String(),
      'type': type,
      'data': data,
      'isRead': isRead,
    };
  }
}

class AppNotificationSnapshot {
  static Future<Map<int, AppNotification>> getAll(String userId) async {
    final response = await Supabase.instance.client.from('Notifications').select('*').eq('userId', userId);
    final notifications = (response as List).map((item) {
      return AppNotification.fromJson(item);
    }).toList();

    return {
      for (final notification in notifications) notification.id!: notification,
    };
  }

  static listenGroupChange(Map<int, AppNotification> maps, {Function()? onNotify}) {
    listenDataChange<AppNotification>(
      maps,
      channel: "public:Notifications",
      table: "Notifications",
      fromJson: (json) => AppNotification.fromJson(json),
      getID: (t) => t.id,
      onNotify: onNotify,
    );
  }

  static unsubscribeListenGroupChange() {
    unsubscribeListenDataChange(channel: "public:Notifications");
  }
}
