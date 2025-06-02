import 'package:flutter/material.dart';

import '../models/notification_model.dart';
import '../utils/time_utils.dart';

class NotificationTile extends StatelessWidget {
  final AppNotification notification;
  const NotificationTile({required this.notification});

  Widget build(BuildContext context) {
    Widget leadingIcon = Icon(Icons.notifications, size: 40, color: Colors.grey);
    if(notification.type != null){
      if (notification.type!.contains('group')) {
        leadingIcon = Icon(Icons.groups, size: 40, color: Colors.blue);
      } else if (notification.type!.contains('funding')) {
        leadingIcon = Icon(Icons.attach_money, size: 40, color: Colors.green);
      } else if (notification.type!.contains('expense')) {
        leadingIcon = Icon(Icons.money_off, size: 40, color: Colors.red);
      } else if (notification.type!.contains('member')) {
        leadingIcon = Icon(Icons.person, size: 40, color: Colors.orange);
      } else {
        leadingIcon = Icon(Icons.notifications, size: 40, color: Colors.grey);
      }

    }

    return ListTile(
      leading: leadingIcon,
      title: Text(notification.message ?? ""),
      subtitle: Text(timeAgo(notification.timestamp)),
      contentPadding: EdgeInsets.symmetric(vertical: 8, horizontal: 16),
    );
  }
}