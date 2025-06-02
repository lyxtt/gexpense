import 'package:flutter/material.dart';
import 'package:group_expense_management/providers/group_provider.dart';
import 'package:group_expense_management/screens/detail_expense_screen.dart';
import 'package:group_expense_management/screens/expense_statictis_screen.dart';
import 'package:group_expense_management/screens/user_statistic_screen.dart';
import 'package:group_expense_management/widgets/avatar_widget.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/expense_model.dart';
import '../providers/expense_provider.dart';

class ExpenseListScreen extends StatefulWidget {
  final int groupId;
  const ExpenseListScreen({super.key, required this.groupId});

  @override
  State<ExpenseListScreen> createState() => _ExpenseListScreenState();
}

class _ExpenseListScreenState extends State<ExpenseListScreen> {

  Map<String, List<IncomeExpense>> _groupExpensesByDate(List<IncomeExpense> expenses) {
    Map<String, List<IncomeExpense>> grouped = {};

    for (var e in expenses) {
      String dateKey = DateFormat('yyyy-MM-dd').format(e.spentAt!);
      grouped.putIfAbsent(dateKey, () => []).add(e);
    }

    final sortedEntries = grouped.entries.toList()
      ..sort((a, b) => b.key.compareTo(a.key));

    return Map.fromEntries(sortedEntries);
  }
  double _calculateTotal(List<IncomeExpense> expenses) {
    return expenses.fold(0.0, (sum, item) => sum + (item.amount ?? 0));
  }

  @override
  Widget build(BuildContext context) {
    final group = Provider.of<GroupProvider>(context).groups[widget.groupId];
    final expenses = group!.incomeExpenses;
    final groupedByDate = _groupExpensesByDate(expenses);

    double totalExpenses = _calculateTotal(expenses);
    double totalPayments = 0; // You can calculate this as needed
    double balance = totalPayments - totalExpenses;

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const TabBar(
            tabs: [
              Tab(text: 'Balance'),
              Tab(text: 'Statistics'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                // === BALANCE TAB ===
                Column(
                  children: [
                    // Summary Card
                    Card(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 4,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                children: [
                                  const Icon(Icons.account_balance_wallet, color: Colors.orange, size: 32),
                                  const SizedBox(height: 8),
                                  const Text("Your Balance", style: TextStyle(fontWeight: FontWeight.bold)),
                                  Text("${group.balance.toStringAsFixed(2)}",
                                      style: const TextStyle(fontSize: 18, color: Colors.green)),
                                ],
                              ),
                            ),
                            Expanded(
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.payment, color: Colors.blue),
                                      const SizedBox(width: 8),
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text("Incomes", style: TextStyle(fontWeight: FontWeight.w600)),
                                          Text("${group.totalIncome.toStringAsFixed(2)}",
                                              style: const TextStyle(color: Colors.blue)),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.attach_money, color: Colors.red),
                                      const SizedBox(width: 8),
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text("Expenses", style: TextStyle(fontWeight: FontWeight.w600)),
                                          Text("${totalExpenses.toStringAsFixed(2)}",
                                              style: const TextStyle(color: Colors.red)),
                                        ],
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Expense List (grouped by date)
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        children: groupedByDate.entries.map((entry) {
                          String date = entry.key;
                          List<IncomeExpense> expensesForDate = entry.value;

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                DateFormat('EEEE, MMM d, yyyy').format(DateTime.parse(date)),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.deepOrange,
                                ),
                              ),
                              const SizedBox(height: 6),
                              ...expensesForDate.map((e) => Column(
                                children: [
                                  GestureDetector(
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => DetailExpenseScreen(incomeExpense: e),
                                        ),
                                      );
                                    },
                                    child: ListTile(
                                      leading: AvatarWidget(imageUrl: e.member!.avatar),
                                      title: Text(
                                        e.title,
                                        style: const TextStyle(fontWeight: FontWeight.w600),
                                      ),
                                      subtitle: Text("Paid by ${e.member!.userName} • ${e.status}"),
                                      trailing: Text(
                                        "${e.amount.toStringAsFixed(0)}₫",
                                        style: const TextStyle(
                                          color: Colors.redAccent,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const Divider(height: 0),
                                ],
                              )),
                              const SizedBox(height: 20),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),

                // === STATISTICS TAB ===

                  ExpenseStatsScreen(groupId: widget.groupId),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String label, double value, Color color) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(
          value.toStringAsFixed(0),
          style: TextStyle(color: color, fontSize: 16),
        ),
      ],
    );
  }
}
