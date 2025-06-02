import 'package:flutter/material.dart';
import 'package:group_expense_management/widgets/avatar_widget.dart';
import 'package:provider/provider.dart';

import '../providers/group_provider.dart';
import '../utils/group_utils.dart';

class GroupFundTab extends StatelessWidget {
  final int groupId;
  const GroupFundTab({super.key, required this.groupId});

  @override
  Widget build(BuildContext context) {
    return Consumer<GroupProvider>(
      builder: (context, groupProvider, _) {
        final group = groupProvider.groups[groupId];

        if (group == null) {
          return const Center(child: Text("Group not found"));
        }

        final data = GroupUtils.extractCurrentFundAndFunders(group);
        final currentFund = data['currentFund'] as double;
        final funders = data['funders'] as List<Map<String, dynamic>>;

        return Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.orange[50],
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.account_balance_wallet, color: Colors.orangeAccent),
                    const SizedBox(width: 12),
                    Text(
                      "Current Fund",
                      style: TextStyle(fontSize: 16, color: Colors.orangeAccent[700]),
                    ),
                    const Spacer(),
                    Text(
                      "\$${group.budgetAmount?.toStringAsFixed(2)}",
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.orangeAccent,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                "Members Contributed:",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ListView.separated(
                  itemCount: funders.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final f = funders[index];
                    return Material(
                      elevation: 1,
                      borderRadius: BorderRadius.circular(12),
                      color: Colors.white,
                      child: ListTile(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        tileColor: Colors.white,
                        leading: AvatarWidget(
                          imageUrl: groupProvider.allUsersMap[f['userId']!]?.avatar,
                        ),
                        title: Text(
                          groupProvider.allUsersMap[f['userId']!]?.userName ?? "Unknown",
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                        subtitle: Text("Date: ${f['time']}"),
                        trailing: Text(
                          "\$${f['amount']}",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.orangeAccent,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

