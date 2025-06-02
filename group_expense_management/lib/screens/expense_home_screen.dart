import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/group_model.dart';
import '../providers/group_provider.dart';
import 'group_details_screen.dart';
import 'group_expense_screen.dart';

class ExpenseHomeScreen extends StatefulWidget {
  const ExpenseHomeScreen({super.key});

  @override
  State<ExpenseHomeScreen> createState() => _ExpenseHomeScreenState();
}

class _ExpenseHomeScreenState extends State<ExpenseHomeScreen> {
  @override
  void initState() {
    super.initState();
    // Future.microtask(() => context.read<GroupProvider>().fetchAllGroups());
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF7F0), // Light orange background
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Group List",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange, // Orange for group title
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            _buildGroupList(),
          ],
        ),
      ),
    );
  }

  Widget _buildMoneyInfo() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _moneyTile("Total Group Income", "₫12,000,000", Colors.green),
          _moneyTile("Total Expenses", "₫8,500,000", Colors.red),
        ],
      ),
    );
  }

  Widget _moneyTile(String label, String amount, Color color) {
    return Container(
      width: MediaQuery.of(context).size.width * 0.43,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.4), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 14, color: Colors.black54)),
          const SizedBox(height: 6),
          Text(amount,
              style: TextStyle(
                  fontSize: 18, color: color, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildGroupList() {
    return Consumer<GroupProvider>(
      builder: (context, groupProvider, child) {
        if (groupProvider.isLoading) {
          return const Expanded(
            child: Center(child: CircularProgressIndicator()),
          );
        }
        // final groups = groupProvider.groupsList;
        debugPrint(groupProvider.groups.toString());
        //chỉ lấy nhóm được mời hoặc đã tham gia
        final groups = groupProvider.groupsList.where((group) => group.currentMember?.status == "joined"
            || group.currentMember?.status == "invited" ).toList();
        print(groupProvider.groupsList.length);

        if (groups.isEmpty) {
          return const Expanded(
              child: Center(child: Text("No groups available.")));
        }

        return Expanded(
          child: ListView.builder(
            itemCount: groups.length,
            itemBuilder: (context, index) {
              final group = groups[index];
              final double progress = group.totalIncome == 0 ? 0 : group.totalExpense / group.totalIncome;
              return Card(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                elevation: 0,
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border.all(
                        color: Colors.orange.withOpacity(0.3), width: 1.0),
                    borderRadius: BorderRadius.circular(16),
                  ),

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: group.avatar != null &&
                            group.avatar!.isNotEmpty
                            ? CircleAvatar(
                          backgroundImage: NetworkImage(group.avatar!),
                        )
                            : CircleAvatar(
                          backgroundColor: Colors.orange.withOpacity(0.2),
                          child: const Icon(Icons.group,
                              color: Colors.orange),
                        ),
                        title: Text(
                          group.name,
                          style: const TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 16),
                        ),
                        trailing:
                        const Icon(Icons.chevron_right, color: Colors.grey),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  GroupDetailScreen(groupId: group.id),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _infoTile(Icons.trending_up, "Expense",
                              "₫${group.totalExpense.toStringAsFixed(0)}", Colors.red),
                          _infoTile(Icons.account_balance_wallet, "Balance",
                              "₫${group.balance.toStringAsFixed(0)}", Colors.green),
                        ],
                      ),
                      const SizedBox(height: 10),
                      // Progress Bar with logic
                      Builder(builder: (context){
                        final income = group.totalIncome ?? 0;
                        final expense = group.totalExpense ?? 0;
                        final rawProgress = income == 0 ? 0.0 : expense / income;
                        final progress = rawProgress.clamp(0.0, 1.0);
                        final isOverBudget = expense > income;
                        final hasExpenseOnly = income == 0 && expense > 0;

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 8,
                                backgroundColor: Colors.grey.shade200,
                                color: isOverBudget || hasExpenseOnly ? Colors.red : Colors.orange,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Align(
                              alignment: Alignment.centerRight,
                              child: Text(
                                income == 0
                                    ? "No income yet"
                                    : "${(rawProgress * 100).toStringAsFixed(0)}% used",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: hasExpenseOnly ? Colors.red : Colors.black54,
                                  fontWeight: hasExpenseOnly ? FontWeight.bold : FontWeight.normal,
                                ),
                              ),
                            ),
                          ],
                        );
                      })
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _infoTile(IconData icon, String label, String value, Color color) {
    return Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(fontSize: 12, color: Colors.black54)),
            Text(value,
                style: TextStyle(
                    fontSize: 14, fontWeight: FontWeight.bold, color: color)),
          ],
        )
      ],
    );
  }

}
