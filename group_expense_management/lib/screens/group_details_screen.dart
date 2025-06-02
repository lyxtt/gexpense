import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:group_expense_management/models/group_model.dart';
import 'package:group_expense_management/providers/group_provider.dart';
import 'package:group_expense_management/screens/add_expense_screen.dart';
import 'package:group_expense_management/screens/add_group_screen.dart';
import 'package:group_expense_management/screens/call_for_fund_screen.dart';
import 'package:group_expense_management/screens/chat_screen.dart';
import 'package:group_expense_management/screens/group_expense_screen.dart';
import 'package:group_expense_management/screens/settings_group_screen.dart';
import 'package:provider/provider.dart';
import '../widgets/confirm_dialog.dart';
import 'add_member.dart';
import 'expense_list_screen.dart';
import 'contribute_screen.dart';
import 'view_member_list_screen.dart';
import 'owed_by_group_tab.dart';

class GroupDetailScreen extends StatefulWidget {
  final int groupId;

  const GroupDetailScreen({
    super.key,
    required this.groupId,
  });

  @override
  State<GroupDetailScreen> createState() => _GroupDetailScreenState();
}
class _GroupDetailScreenState extends State<GroupDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _selectedSubTabIndex = 0;
  bool _showFloatingMenu = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final group = Provider.of<GroupProvider>(context, listen: false)
          .groups[widget.groupId];
      print(group?.currentMember);
      if (group?.currentMember?.status == 'invited') {
        _showJoinGroupDialog(widget.groupId);
      }
    });
  }

  void _showJoinGroupDialog(int groupId) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return ConfirmDialog(
          title: "Confirm Join Group",
          content: "You have been invited to the group. Do you want to join this group?",
          cancelText: "No",
          confirmText: "Join",
          onCancel: () async {

            Navigator.of(dialogContext).pop();
            final groupProvider = Provider.of<GroupProvider>(context, listen: false);
            await groupProvider.respondToGroupInvite(groupId, "rejected");
          },
          onConfirm: () async {
            final groupProvider = Provider.of<GroupProvider>(context, listen: false);
            await groupProvider.respondToGroupInvite(groupId, "joined");
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<GroupProvider>(
      builder: (context, groupProvider, child) {
        final group = groupProvider.groups[widget.groupId];

        if (group == null) {
          return Scaffold(
            appBar: AppBar(title: const Text("Group not found")),
            body: const Center(child: Text("Group not exist")),
          );
        }

        return DefaultTabController(
          length: 3,
          child: Scaffold(
            appBar: AppBar(
              title: Text(group.name),
              backgroundColor: const Color(0xFFFF7043),
              bottom: TabBar(
                controller: _tabController,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white70,
                indicatorColor: Colors.white,
                tabs: const [
                  Tab(text: "Expenses"),
                  Tab(text: "Contribute Fund"),
                  Tab(text: "Pending payment"),
                ],
              ),
            ),
            body: Stack(
              children: [
                Container(
                  color: const Color(0xFFFFF7F0),
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      ExpenseListScreen(groupId: group.id),
                      ContributeScreen(groupId: widget.groupId,),
                      OwedByGroupTab(groupId: widget.groupId,),
                    ],
                  ),
                ),
                if (_showFloatingMenu)
                  GestureDetector(
                    onTap: () => setState(() => _showFloatingMenu = false),
                    child: Container(
                      color: Colors.black.withOpacity(0.4),
                    ),
                  ),
                if (_showFloatingMenu)
                  Positioned(
                    bottom: 150,
                    right: 20,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _buildMenuOption(Icons.add_circle_outline_sharp, "Add Funding", () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CallForFundScreen(group: group),
                            ),
                          );
                          setState(() => _showFloatingMenu = false);
                        }),
                        const SizedBox(height: 12),
                        _buildMenuOption(Icons.monetization_on_outlined, "Add Expense", () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => AddExpenseScreen(groupId: group.id,),
                            ),
                          );
                          setState(() => _showFloatingMenu = false);
                        }),
                        const SizedBox(height: 12),
                        _buildMenuOption(Icons.person_add_alt_1_outlined, "Add Members", () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => AddMemberScreen(groupId: group.id)
                            ),
                          );
                        }),
                        const SizedBox(height: 12),
                        _buildMenuOption(Icons.person_rounded, "View Members", () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => ViewMembersListScreen(group: group,)
                            ),
                          );
                        }),
                        const SizedBox(height: 12),
                        _buildMenuOption(Icons.settings, "Setting", () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => GroupSettingsTab(groupId: widget.groupId,)
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                Positioned(
                  bottom: MediaQuery.of(context).size.height * 0.10,
                  right: 20,
                  child: FloatingActionButton(
                    heroTag: "manage_tag",
                    backgroundColor: Colors.orange,
                    child: Icon(_showFloatingMenu ? Icons.close : Icons.add),
                    onPressed: () => setState(() => _showFloatingMenu = !_showFloatingMenu),
                  ),
                ),
                Positioned(
                  bottom: MediaQuery.of(context).size.height * 0.02,
                  right: 20,
                  child: FloatingActionButton(
                    heroTag: "chat_tag",
                    backgroundColor: Colors.orange,
                    child: Icon(Icons.chat,),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChatScreen(groupId: group.id, type: "group"),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMenuOption(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 8,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.orange),
            const SizedBox(width: 10),
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
