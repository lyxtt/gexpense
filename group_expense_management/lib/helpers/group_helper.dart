import 'dart:convert';

import '../models/group_model.dart';

Group? parseGroup(dynamic data) {
  try {
    if (data is Map) {
      return Group.fromJson(Map<String, dynamic>.from(data));
    } else if (data is String) {
      final decoded = jsonDecode(data);
      return Group.fromJson(Map<String, dynamic>.from(decoded));
    }
  } catch (e) {
    print("Lỗi parse group: $e");
  }
  return null;
}
