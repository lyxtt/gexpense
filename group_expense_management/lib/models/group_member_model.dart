import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../helpers/supabase_helper.dart';
import 'group_model.dart';
import 'user_model.dart';

class GroupMember{
  final int? id;
  final int? groupId;
  final String userId;
  final String? role;
  final DateTime? joinedAt;
  final String? status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  final String? userName;
  UserModel? user;
  GroupMember({
    this.id,
    this.groupId,
    required this.userId,
    this.role,
    this.joinedAt,
    this.status,
    this.createdAt,
    this.updatedAt,
    this.userName,
    this.user
  });

  factory GroupMember.fromJson(Map<String, dynamic> json) {
    return GroupMember(
      id: json['id'],
      groupId: json['groupId'],
      userId: json['userId'],
      role: json['role'],
      joinedAt: json['joinedAt'] != null ? DateTime.parse(json['joinedAt']) : null,
      status: json['status'],
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'])
          : null,
      userName: json['AspNetUsers'] != null
          ? UserModel.fromJson(json['AspNetUsers']).userName
          : json['userName'],
      user: json['AspNetUsers'] != null
          ? UserModel.fromJson(json['AspNetUsers'])
          : null,
    );
  }


  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'groupId': groupId ?? 0,
      'userId': userId,
      'role': role,
      'joinedAt': joinedAt?.toUtc().toIso8601String(),
      'status': status,
      'createdAt': createdAt?.toUtc().toIso8601String(),
      'updatedAt': updatedAt?.toUtc().toIso8601String(),
      'user': [],
    };
  }

  @override
  String toString() {
    return "$id, groupid: $groupId, userid: $userId, role: $role, joinedAt: $joinedAt, User: ${user?.userName}";
  }
  @override
  bool operator ==(Object other) {
    return other is GroupMember && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

class GroupMemberSnapshot {
  static Future<Map<int, GroupMember>> getAll(int groupId) async {
    final response = await Supabase.instance.client
        .from('GroupMembers')
        .select('''
          *,
          AspNetUsers (id, userName)
        ''')
        .eq('groupId', groupId);

    final members = (response as List).map((item) {
      return GroupMember.fromJson({
        'id': item['Id'],
        'userId': item['user']['id'],
        'status': item['status'],
        'role': item['role'],
        'joinedAt': item['joinedAt'],
      });
    }).toList();

    return {
      for (final f in members) f.id!: f,
    };
  }

  static listenGroupMembersChange(Map<int, Group> maps, {Function()? notifyListeners}) {
    listenDataInListChange<GroupMember, Group>(
      maps,
      channel: "public:GroupMembers",
      table: "GroupMembers",
      fromJson: (json) => GroupMember.fromJson(json),
      getID: (member) => member.id!,
      getParentId: (t) => Future.value(t.groupId),
      getListFromParent: (group) => group.members,
      updateRelativeInformation: (GroupMember changedMember) async {
        final userResponse = await Supabase.instance.client
            .from('AspNetUsers')
            .select()
            .eq('id', changedMember.userId)
            .single();

        if (userResponse != null) {
          changedMember.user = UserModel.fromJson(userResponse);
        }
        if(maps[changedMember.groupId]!.currentMember != null && maps[changedMember.groupId]!.currentMember!.userId == changedMember.userId)
          maps[changedMember.groupId]!.currentMember = changedMember;
        print("lay thong tin lien quan den member");
        print(jsonEncode(maps[changedMember.groupId]!));
      },
      onNotify: notifyListeners
    );
  }
  static unsubscribeListenGroupChange() {
    unsubscribeListenDataChange(channel: "public:GroupMembers");
  }
}
