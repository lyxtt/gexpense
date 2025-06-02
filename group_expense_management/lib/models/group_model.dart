import 'dart:convert';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../helpers/supabase_helper.dart';
import 'category_model.dart';
import 'expense_model.dart';
import 'funding_model.dart';
import 'group_member_model.dart';
import 'user_model.dart';

class Group {
  final int id;
  final String name;
  final String? avatar;
  final String? description;
  final String? link;
  final double? budgetAmount;
  final double? alertThreshold;
  final String status;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? createdBy;
  final String? updatedBy;
  GroupMember? currentMember;
  List<GroupMember> members;
  List<Category> categories;
  List<IncomeExpense> incomeExpenses;
  List<Funding> fundings;

  double get totalIncome {
    return budgetAmount ?? 0.0;
  }
  double get totalExpense {
    return incomeExpenses
        .where((e) => e.type == 'expense')
        .fold(0.0, (sum, e) => sum + (e.amount ?? 0));
  }
  double get balance => totalIncome - totalExpense;
  List<GroupMember> get memberInGroup {
    return members.where((m) => m.status != "out" && m.status != "invited").toList();
  }
  List<IncomeExpense> get expenseUnsettle {
    return incomeExpenses.where((ie) => ie.status == "unpaid").toList();
  }
  Group({
    required this.id,
    required this.name,
    this.avatar,
    this.description,
    this.link,
    this.budgetAmount,
    this.alertThreshold,
    required this.status,
    this.createdAt,
    this.updatedAt,
    this.createdBy,
    this.updatedBy,
    this.currentMember,
    this.members = const [],
    this.categories = const [],
    this.incomeExpenses = const [],
    this.fundings = const [],
  });

  factory Group.fromJson(Map<String, dynamic> json) {
    final members = (json['GroupMembers'] as List<dynamic>?)
        ?.map((e) => GroupMember.fromJson(e))
        .toList() ?? [];
    return Group(
      id: json['id'],
      name: json['name'],
      avatar: json['avatar'] ?? "",
      description: json['description'],
      link: json['link'],
      budgetAmount: json['budgetAmount']?.toDouble(),
      alertThreshold: json['alertThreshold']?.toDouble(),
      status: json['status'],
      createdAt: json['createdAt'] != null ? DateTime.parse(json['createdAt']) : null,
      updatedAt: json['updatedAt'] != null ? DateTime.parse(json['updatedAt']) : null,
      createdBy: json['createdBy'],
      updatedBy: json['updatedBy'],
      currentMember: json['currentMember'] != null
          ? GroupMember.fromJson(json['currentMember'])
          : null,
      members: (json['GroupMembers'] as List<dynamic>?)
          ?.map((e){print(e["groupId"]); return GroupMember.fromJson(e);})
          .toList() ??
          [],
      categories: (json['Categories'] as List<dynamic>?)
          ?.map((e) { return Category.fromJson(e);})
          .toList() ??
          [],
      incomeExpenses: (json['IncomeExpenses'] as List<dynamic>?)
          ?.map((e) => IncomeExpense.fromJson(e))
          .toList() ??
          [],

      fundings: (json['Fundings'] as List<dynamic>?)
          ?.map((e) => Funding.fromJson(e, members))
          .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'avatar': avatar,
      'description': description,
      'link': link,
      'budgetAmount': budgetAmount,
      'alertThreshold': alertThreshold,
      'status': status,
      'createdAt': createdAt?.toUtc().toIso8601String(),
      'currentMember': currentMember,
      'updatedAt': updatedAt?.toUtc().toIso8601String(),
      'createdBy': createdBy,
      'updatedBy': updatedBy
    };
  }

  @override
  String toString() {
    return 'Group{id: $id, name: $name, avatar: $avatar, link: $link, budget: $budgetAmount, alert: $alertThreshold}';
  }
}
class GroupSnapshot {
  static Future<Map<int, Group>> getAll(String userId) async {
    print("before");
    final response =
        await Supabase.instance.client.from('GroupMembers').select('''
          group:Groups (*,
            GroupMembers(*
            , AspNetUsers(id, avatar, email, userName, deviceToken)),
            Categories: GroupCategories(Categories(*)),
            Fundings(*, FundContributions(*)),
            IncomeExpenses(*, AspNetUsers(*), Categories(*))
          ),
          user: AspNetUsers (id, userName, status),
          id,
          role,
          joinedAt,
          status
        ''').eq('userId', userId);
    final groups = (response as List).map((item) {
      final groupJson = item['group'] as Map<String, dynamic>;
      groupJson["currentMember"] = {
        'id': item['id'],
        'userId': item['user']['id'],
        'userName': item['user']['userName'],
        'status': item['status'],
        'role': item['role'],
        'joinedAt': item['joinedAt'],
      };
      final groupCategories = groupJson["Categories"];
      if (groupCategories is List) {
        groupJson["Categories"] = groupCategories.map((e) {
          final cat = e["Categories"] as Map<String, dynamic>;
          cat["groupId"] = groupJson["id"];
          return cat;
        }).toList();
      }
      print(groupJson["currentMember"]);
      return Group.fromJson(groupJson);
    }).toList();

    return {
      for (final group in groups) group.id!: group,
    };
  }

  static listenGroupChange(Map<int, Group> maps, String userId, {Function()? notifyListeners}) {
    listenDataChange<Group>(
      maps,
      channel: "public:Groups",
      table: "Groups",
      fromJson: (json) => Group.fromJson(json),
      getID: (t) => t.id,
      onNotify: notifyListeners,
      updateRelativeInformation: (Group changedGroup) async{
        final groupId = changedGroup.id;

        if (groupId == null) return;

        final response = await Supabase.instance.client
            .from('GroupMembers')
            .select('''
            group:Groups (*,
            GroupMembers(*
            , AspNetUsers(id, avatar, email, userName, deviceToken)),
            Categories: GroupCategories(groupId, Categories(*)),
            Fundings(*, FundContributions(*)),
            IncomeExpenses(*, AspNetUsers(*), Categories(*))
          ),
          user: AspNetUsers (id, userName, status),
          id,
          role,
          joinedAt,
          status
          ''')
            .eq('groupId', groupId)
            .eq('userId', userId)
            .single();

        if (response != null) {
          final groupJson = response['group'];
          groupJson["currentMember"] = {
            'id': response['id'],
            'userId': response['user']['id'],
            'userName': response['user']['userName'],
            'status': response['status'],
            'role': response['role'],
            'joinedAt': response['joinedAt'],
          };
          final groupCategories = groupJson["Categories"];
          if (groupCategories is List) {
            groupJson["Categories"] = groupCategories.map((e) {
              final cat = e["Categories"] as Map<String, dynamic>;
              cat["groupId"] = groupJson["id"];
              return cat;
            }).toList();
          }
          print(groupJson);
          final updatedGroup = Group.fromJson(groupJson);

          maps[groupId] = updatedGroup;

          notifyListeners?.call();
        }
      }
    );
  }

  static unsubscribeListenGroupChange() {
    unsubscribeListenDataChange(channel: "public:Groups");
  }
}
