import 'package:group_expense_management/models/group_member_model.dart';
import 'package:group_expense_management/providers/funding_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../helpers/supabase_helper.dart';
import 'fund_contribution_model.dart';
import 'group_model.dart';

class Funding {
  final int? id;
  final int groupId;
  final String title;
  final double totalGoal;
  final double amountPerMember;
  final double? actualFund;
  final String? description;
  final DateTime? deadline;
  final String? status;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  List<FundContribution>? contributions;
  List<GroupMember>? unpaidMembers;
  List<GroupMember> get unpaid {
    final paidUserIds = contributions?.map((c) => c.userId).toSet() ?? {};
    return unpaidMembers
        ?.where((m) => (
    m.status != "invited" &&
        m.status != "rejected" &&
        m.status != "out" &&
        !paidUserIds.contains(m.userId)))
        .toList() ??
        [];
  }

  Funding({
    this.id,
    required this.groupId,
    required this.title,
    required this.totalGoal,
    required this.amountPerMember,
    this.actualFund,
    this.description,
    this.deadline,
    this.status,
    this.createdAt,
    this.updatedAt,
    this.contributions,
    this.unpaidMembers
  });

  factory Funding.fromJson(Map<String, dynamic> json, List<GroupMember>? allMembers){
    List<FundContribution> contributions = json['FundContributions'] != null
        ? List<FundContribution>.from(json['FundContributions'].map((x) => FundContribution.fromJson(x)))
        : [];

    final paidUserIds = contributions.map((c) => c.userId).toSet();
    if(allMembers == null) allMembers = [];
    final unpaid = allMembers
        .where((m) => !paidUserIds.contains(m.userId))
        .toList();
    return Funding(
      id: json['id'],
      groupId: json['groupId'],
      title: json['title'],
      totalGoal: (json['totalGoal'] as num).toDouble(),
      amountPerMember: (json['amountPerMember'] as num).toDouble(),
      actualFund: json['actualFund'] != null
          ? (json['actualFund'] as num).toDouble()
          : null,
      description: json['description'],
      deadline: DateTime.parse(json['deadline']),
      status: json['status'],
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'])
          : null,
      contributions: contributions,
      unpaidMembers: unpaid,
    );
  }


  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'groupId': groupId,
      'totalGoal': totalGoal,
      'deadline': deadline?.toIso8601String(),
      'amountPerMember': amountPerMember,
      'actualFund': actualFund,
      'description': description,
      'status': status,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String()
    };
  }

  @override
  bool operator ==(Object other) {
    return other is Funding && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
class FundingSnapshot {

  static Future<Map<int, Funding>> getAll(int groupId, List<GroupMember> allMembers) async {
    final response =
    await Supabase.instance.client.from('Fundings').select('*').eq('groupId', groupId);
    final fundings = (response as List).map((item) {
      return Funding.fromJson(item, allMembers);
    }).toList();
    return {
      for (final f in fundings) f.id!: f,
    };
  }
  static listenChange(Map<int, Group> maps, {Function()? notifyListeners}) {
    listenDataInListChange<Funding, Group>(
        maps,
        channel: "public:Fundings",
        table: "Fundings",
        fromJson: (json) {
          int groupId = json['groupId'];
          List<GroupMember> members = maps[groupId]?.members ?? [];
          return Funding.fromJson(json, members);
        },
        getID: (t) => t.id!,
        getParentId: (t) => Future.value(t.groupId),
        getListFromParent: (group) => group.fundings,
        updateRelativeInformation: (Funding changedMember) async{
          print("fund was called ${changedMember.id!}");
          final contributions = await Supabase.instance.client
              .from('FundContributions')
              .select("*")
              .eq('fundingId', changedMember.id!);

          if (contributions != null && contributions is List) {
            changedMember.contributions = contributions
                .map((e) => FundContribution.fromJson(e as Map<String, dynamic>))
                .toList();
            print("contributions length: ${changedMember.contributions!.length}");
            final paidUserIds = changedMember.contributions!
                .map((c) => c.userId)
                .toSet();

            changedMember.unpaidMembers = maps[changedMember.groupId]?.members
                .where((m) => !paidUserIds.contains(m.userId))
                .toList() ?? [];
            notifyListeners?.call();
            print("unpaid members length: ${changedMember.unpaid!.length}");
          }
        },
        onNotify: notifyListeners
    );
  }

  static unsubscribeListenChange() {
    unsubscribeListenDataChange(channel: "public:Fundings");
  }
}