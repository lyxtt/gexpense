import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import '../helpers/supabase_helper.dart';
import 'category_model.dart';
import 'user_model.dart';
import 'group_model.dart';

class IncomeExpense {
  final int? id;
  final String title;
  final double amount;
  final int? memberId;
  final int? groupId;
  final String? userId;
  final String type;
  final DateTime? spentAt;
  final String? description;
  final String? billImg;
  final int? categoryId;
  final String? status;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? createdBy;
  final String? updatedBy;
  Category? category;
  UserModel? member;

  IncomeExpense({
    this.id,
    this.memberId,
    this.groupId,
    this.userId,
    required this.type,
    this.categoryId,
    required this.title,
    required this.amount,
    this.description,
    this.spentAt,
    this.billImg,
    this.status,
    this.createdAt,
    this.updatedAt,
    this.createdBy,
    this.updatedBy,
    this.category,
    this.member,
  });

  factory IncomeExpense.fromJson(Map<String, dynamic> json) {

    return IncomeExpense(
      id: json['id'],
      memberId: json['memberId'],
      groupId: json['groupId'],
      userId: json['userId'],
      type: json['type'],
      categoryId: json['categoryId'],
      title: json['title'],
      amount: (json['amount'] as num).toDouble(),

      description: json['description'],
      spentAt: json['spentAt'] != null ? DateTime.parse(json['spentAt']) : null,
      billImg: json['billImg'],
      status: json['status'],
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'])
          : null,
      createdBy: json['createdBy'],
      updatedBy: json['updatedBy'],
      category: json['Categories'] != null ? Category.fromJson(json['Categories']) : null,
      member: json['AspNetUsers'] != null ? UserModel.fromJson(json['AspNetUsers']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'billImg': billImg,
      'type': status,
      'spentAt': spentAt?.toUtc().toIso8601String(),
      'memberId': memberId,
      'groupId': groupId,
      'userId': userId,
      'categoryId': categoryId,
      'createdAt': createdAt?.toUtc().toIso8601String(),
      'updatedAt': updatedAt?.toUtc().toIso8601String(),
      'createdBy': createdBy,
      'updatedBy': updatedBy,
    };
  }
  @override
  bool operator ==(Object other) {
    return other is IncomeExpense && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

class IncomeExpenseSnapshot {
  static Future<Map<int, IncomeExpense>> getAll(int groupId) async {
    final response =
    await Supabase.instance.client.from('IncomeExpenses').select('*').eq('groupId', groupId);
    final incomeExpenses = (response as List).map((item) {
      return IncomeExpense.fromJson(item);
    }).toList();
    return {
      for (final ie in incomeExpenses) ie.id!: ie,
    };
  }
  static listenChange(Map<int, Group> maps, {Function()? notifyListeners}) {
    listenDataInListChange<IncomeExpense, Group>(
      maps,
      channel: "public:IncomeExpenses",
      table: "IncomeExpenses",
      fromJson: (json) => IncomeExpense.fromJson(json),
      getID: (t) => t.id!,
      getParentId: (t) => Future.value(t.groupId),
      getListFromParent: (group) => group.incomeExpenses,
      updateRelativeInformation: (IncomeExpense changedMember) async {
        final userResponse = await Supabase.instance.client
            .from('AspNetUsers')
            .select()
            .eq('id', changedMember.userId!)
            .single();
        final categoryResponse = await Supabase.instance.client
            .from('Categories')
            .select()
            .eq('id', changedMember.categoryId!)
            .single();
        if (userResponse != null) {
          changedMember.member = UserModel.fromJson(userResponse);
        }
        if (categoryResponse != null) {
          changedMember.category = Category.fromJson(categoryResponse);
        }
        print("da them expense moi");
        print(changedMember.member);
      },
      onNotify: notifyListeners,
    );
  }

  static unsubscribeListenChange() {
    unsubscribeListenDataChange(channel: "public:IncomeExpenses");
  }
}