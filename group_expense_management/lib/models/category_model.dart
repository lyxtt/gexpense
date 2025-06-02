import 'package:group_expense_management/helpers/supabase_helper.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'expense_model.dart';
import 'group_model.dart';

class Category {
  final int? id;
  final int? groupId;
  final String name;
  final String? icon;
  final double? budgetAmount;
  final double? alertThreshold;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final List<IncomeExpense>? incomeExpenses;

  Category({
    this.id,
    this.groupId,
    required this.name,
    this.icon,
    this.budgetAmount,
    this.alertThreshold,
    this.createdAt,
    this.updatedAt,
    this.incomeExpenses,
  });

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: json['id'],
      groupId: json['groupId'],
      name: json['name'],
      icon: json['icon'],
      budgetAmount: (json['budgetAmount'] as num?)?.toDouble(),
      alertThreshold: (json['alertThreshold'] as num?)?.toDouble(),
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'])
          : null,
      incomeExpenses: json['incomeExpenses'] != null
          ? List<IncomeExpense>.from(
          json['incomeExpenses'].map((x) => IncomeExpense.fromJson(x)))
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'groupId': groupId,
      'name': name,
      'icon': icon,
      'budgetAmount': budgetAmount,
      'alertThreshold': alertThreshold,
      'createdAt': createdAt?.toUtc().toIso8601String(),
      'updatedAt': updatedAt?.toUtc().toIso8601String(),
    };
  }
}
class GroupCategory {
  final int? id;
  final int groupId;
  final int categoryId;

  GroupCategory({
    this.id,
    required this.groupId,
    required this.categoryId,
  });

  factory GroupCategory.fromJson(Map<String, dynamic> json) {
    return GroupCategory(
      id: json['id'],
      groupId: json['groupId'],
      categoryId: json['groupId']
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'groupId': groupId,
      'categoryId': categoryId
    };
  }
}
class CategorySnapshot {
  static Future<List<Category>> getAllToList(int groupId) async {
    final supabase = Supabase.instance.client;
    final categoriesResponse = await supabase.from('Categories')
        .select('*')
        .eq('isDefault', true);

    final groupCategories = await supabase
        .from('GroupCategories')
        .select('groupId, Categories(*)')
        .eq('groupId', groupId);

    var categories = (categoriesResponse as List).map((item) {
      return Category.fromJson(item);
    }).toList();

    categories.addAll((groupCategories as List).map((item) {
      final catJson = item["Categories"] as Map<String, dynamic>;
      catJson["groupId"] = item["groupId"];
      return Category.fromJson(catJson);
    }));

    return categories;
  }

  static listenDataGroupCategoriesChange(Map<int, Category> maps, {Function()? notifyListeners}) {
    final supabase = Supabase.instance.client;
    supabase
        .channel("public:GroupCategories")
        .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: "public",
        table: "GroupCategories",
        callback: (payload) async{
          switch (payload.eventType) {
            case PostgresChangeEvent.insert:
            case PostgresChangeEvent.update:
              {
                final t = GroupCategory.fromJson(payload.newRecord);
                final category = await supabase.from('Categories')
                  .select('*')
                  .eq('id', t.categoryId)
                  .single();
                maps[t.categoryId] = category["Categories"];
                notifyListeners?.call();
                break;
              }
            case PostgresChangeEvent.delete:
              {
                maps.remove(payload.oldRecord["categoryId"]);
                notifyListeners?.call();
                break;
              }
            default:
              {}
          }
        })
        .subscribe();
  }
  static Future<List<Category>> getAll(int groupId) async {
    final response =
    await Supabase.instance.client.from('Categories').select('*').eq('isDefault', true);
    final categories = (response as List).map((item) {
      return Category.fromJson(item);
    }).toList();
    return categories;
  }

  static listenChange(Map<int, Group> maps, {Function()? notifyListeners}) {
    listenDataInListChange<Category, Group>(
      maps,
      channel: "public:Categories",
      table: "Categories",
      fromJson: (json) => Category.fromJson(json),
      getID: (t) => t.id!,
      getParentId: (t) async{
        final response = await Supabase.instance.client
            .from('GroupCategories')
            .select('groupId')
            .eq('categoryId', t.id!)
            .single();
        return response['groupId'];
      },
      getListFromParent: (group) => group.categories,
      onNotify: notifyListeners,
    );
  }

  static unsubscribeListenChange() {
    unsubscribeListenDataChange(channel: "public:Categories");
  }

}