import 'package:group_expense_management/models/expense_model.dart';
import 'package:group_expense_management/models/funding_model.dart';
import 'package:group_expense_management/providers/funding_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../helpers/supabase_helper.dart';
import 'group_model.dart';

class FundContribution {
  final int? id;
  final int fundingId;
  final int groupId;
  final int? memberId;
  final String? userId;
  final String? title;
  final double amount;
  final String? description;
  final DateTime? contributionDate;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  FundContribution({
    this.id,
    required this.fundingId,
    required this.groupId,
    this.memberId,
    this.userId,
    this.title,
    required this.amount,
    this.description,
    this.contributionDate,
    this.createdAt,
    this.updatedAt,
  });

  factory FundContribution.fromJson(Map<String, dynamic> json) => FundContribution(
    id: json['id'],
    fundingId: json['fundingId'],
    groupId: json['groupId'],
    userId: json['userId'],
    title: json['title'],
    amount: (json['amount'] as num).toDouble(),
    description: json['description'],
    contributionDate: json['contributionDate'] != null
        ? DateTime.parse(json['contributionDate'])
        : null,
    createdAt: json['createdAt'] != null
        ? DateTime.parse(json['createdAt'])
        : null,
    updatedAt: json['updatedAt'] != null
        ? DateTime.parse(json['updatedAt'])
        : null,
  );


  Map<String, dynamic> toJson() => {
    'id': id,
    'fundingId': fundingId,
    'groupId': groupId,
    'userId': userId,
    'title': title,
    'amount': amount,
    'description': description,
    'contributionDate': contributionDate?.toUtc().toIso8601String(),
    'createdAt': createdAt?.toUtc().toIso8601String(),
    'updatedAt': updatedAt?.toUtc().toIso8601String(),
  };
  @override
  bool operator ==(Object other) {
    return other is FundContribution && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
class FundContributionSnapshot {
  static Future<Map<int, FundContribution>> getAll(int groupId, int fundingId) async {
    final response =
    await Supabase.instance.client
        .from('FundContributions')
        .select('FundContributions(*)')
        .eq('groupId', groupId)
        .eq('fundingId', fundingId);
    final contributions = (response as List).map((item) {
      return FundContribution.fromJson(item);
    }).toList();
    return {
      for (final contribute in contributions) contribute.id!: contribute,
    };
  }
  static listenChange(Map<int, Group> maps, {Function()? notifyListeners}) {
    Supabase.instance.client
        .channel("public:FundContributions")
        .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: "public",
        table: "FundContributions",
        callback: (payload) async{
          switch (payload.eventType) {
            case PostgresChangeEvent.insert:
            case PostgresChangeEvent.update:
              {
                print("fund contribution was changed");
                FundContribution newItem = FundContribution.fromJson(payload.newRecord);
                Group? group = maps[newItem.groupId];
                if (group != null) {
                  final funding = group.fundings.firstWhere((f) => f.id == newItem.fundingId);
                  if(funding == null) return;
                  final index = funding.contributions?.indexWhere((c) => c.id == newItem.id);
                  if (index != -1) {
                    funding.contributions![index!] = newItem;
                  } else {
                    funding.contributions!.add(newItem);
                  }
                  final paidUserIds = funding.contributions!.map((c) => c.userId).toSet();
                  funding.unpaidMembers = group.members.where((m) => !paidUserIds.contains(m.userId)).toList();
                  print("update unpaid members: ${funding.unpaidMembers?.length}");
                  notifyListeners?.call();
                }
                break;
              }
            case PostgresChangeEvent.delete:
              {
                FundContribution oldItem = FundContribution.fromJson(payload.oldRecord);
                final parent = maps[oldItem.groupId];
                if (parent != null) {
                  var funding = parent.fundings.firstWhere((funding) => funding.id == oldItem.fundingId);
                  var list = funding.contributions;
                  if(list != null){
                    list.removeWhere((e) => e.id == oldItem.id);
                    final paidUserIds = list.map((c) => c.userId).toSet();
                    funding.unpaidMembers = parent.members.where((m) => !paidUserIds.contains(m.userId)).toList();

                    notifyListeners?.call();
                  }
                }
                break;
              }
            default:
              {}
          }
        })
        .subscribe();
  }

  static unsubscribeListenChange() {
    unsubscribeListenDataChange(channel: "public:FundContributions");
  }
}