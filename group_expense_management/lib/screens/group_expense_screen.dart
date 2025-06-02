import 'package:flutter/material.dart';
import 'package:group_expense_management/screens/settings_group_screen.dart';

import 'expense_statictis_screen.dart';


class GroupExpenseScreen extends StatefulWidget {
  final int groupId;

  const GroupExpenseScreen({super.key, required this.groupId});

  @override
  _GroupExpenseScreenState createState() => _GroupExpenseScreenState();
}

class _GroupExpenseScreenState extends State<GroupExpenseScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Group Expense Management"),
        backgroundColor: Color(0xFFFF7043),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: "Statictis"),
            Tab(text: "Settings"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          ExpenseStatsScreen(groupId: widget.groupId,),
          GroupSettingsTab(groupId: widget.groupId,),
        ],
      ),
    );
  }
}
