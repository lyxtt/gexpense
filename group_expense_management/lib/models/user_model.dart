import 'package:supabase_flutter/supabase_flutter.dart';

import '../helpers/supabase_helper.dart';
import 'funding_model.dart';
import 'group_model.dart';

class UserModel{
  final String id;
  final String avatar;
  final String email;
  final String userName;
  final String? deviceToken;
  UserModel({
    required this.id,
    required this.avatar,
    required this.email,
    required this.userName,
    this.deviceToken,
  });
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'],
      avatar: json['avatar'] ?? '',
      email: json['email'],
      userName: json['userName'],
      deviceToken: json['deviceToken'] ?? '',
    );
  }
  @override
  bool operator ==(Object other) {
    return other is UserModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
class UserSnapshot {
  static Future<Map<String, UserModel>> getAll() async {
    final response =
    await Supabase.instance.client.from('AspNetUsers').select('*');
    final users = (response as List).map((item) {
      return UserModel.fromJson(item);
    }).toList();
    return {
      for(final user in users) user.id: user,
    };
  }

  static listenChange(Map<String, UserModel> maps, {Function()? notifyListeners}) {
    Supabase.instance.client
        .channel("public:AspNetUsers")
        .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: "public",
        table: "AspNetUsers",
        callback: (payload) {
          switch (payload.eventType) {
            case PostgresChangeEvent.insert:
            case PostgresChangeEvent.update:
              {
                UserModel t = UserModel.fromJson(payload.newRecord);

                print("User changed");
                print(t.toString());
                String id = t.id;
                maps[id] = t;
                notifyListeners?.call();
                break;
              }
            case PostgresChangeEvent.delete:
              {
                maps.remove(payload.oldRecord["id"]);
                notifyListeners?.call();
                break;
              }
            default:
              {}
          }
        })
        .subscribe();
  }

  static unsubscribeListenChange() {
    unsubscribeListenDataChange(channel: "public:AspNetUsers");
  }
}
