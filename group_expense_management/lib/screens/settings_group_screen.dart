import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:group_expense_management/models/group_model.dart';
import 'package:group_expense_management/providers/group_provider.dart';
import 'package:group_expense_management/screens/add_member.dart';
import 'package:group_expense_management/screens/edit_group_screen.dart';
import 'package:group_expense_management/screens/view_member_list_screen.dart';
import 'package:group_expense_management/services/secure_storage_service.dart';
import 'package:group_expense_management/widgets/avatar_widget.dart';
import 'package:provider/provider.dart';

class GroupSettingsTab extends StatefulWidget {
  final int groupId;

  const GroupSettingsTab({super.key, required this.groupId});

  @override
  State<GroupSettingsTab> createState() => _GroupSettingsTabState();
}

class _GroupSettingsTabState extends State<GroupSettingsTab> {

  String? userId;
  @override
  void initState() {
    super.initState();
    _loadUserId();
  }
  Future<void> _loadUserId() async {
    final id = await SecureStorageService.getKey("user_id");
    setState(() {
      userId = id;
    });
  }
  @override
  Widget build(BuildContext context) {
    return Consumer<GroupProvider>(

      builder: (context, groupProvider, _) {
        final group = groupProvider.groups[widget.groupId];
        if (group == null) {
          return const Center(child: Text('Không có dữ liệu nhóm.'));
        }

        return Scaffold(
          appBar: AppBar(
            title: Text("Settings ${group.name}"),
            backgroundColor: const Color(0xFFFF7043),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Group avatar
                GestureDetector(
                  onTap: () {
                    debugPrint('Change group avatar');
                  },
                  child: AvatarWidget(
                    imageUrl: group.avatar,
                    fallbackAsset: 'assets/images/groups_placeholder.png',
                    radius: 50,
                    child: const Align(
                      alignment: Alignment.bottomRight,
                      child: CircleAvatar(
                        radius: 15,
                        backgroundColor: Colors.white,
                        child: Icon(Icons.edit, size: 18, color: Colors.black),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Action icons
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildIconAction(Icons.person_add, 'Add Member', () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AddMemberScreen(groupId: group.id),
                        ),
                      );
                    }),
                    _buildIconAction(Icons.edit, 'Edit Group Info', () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => EditGroupScreen(group: group),
                        ),
                      );
                    }),
                  ],
                ),
                const SizedBox(height: 24),

                _buildRowAction(context, Icons.group, 'View Members', () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ViewMembersListScreen(group: group),
                    ),
                  );
                }),
                const Divider(),

                _buildRowAction(context, Icons.link, 'Group Code', () async{
                  await Clipboard.setData(ClipboardData(text: group.link??"")); // copy text vào clipboard
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Group Code copied to clipboard')),
                  );
                }),

                const Divider(),

                _buildRowAction(
                  context,
                  Icons.exit_to_app,
                  'Leave Group',
                      () => _handleLeaveGroup(context, group),
                  textColor: Colors.red,
                  iconColor: Colors.red,
                ),
                _buildRowAction(
                  context,
                  Icons.group_off_outlined,
                  'Disband Group',
                      () => _handleDisbandGroup(context, group),
                  textColor: Colors.red,
                  iconColor: Colors.red,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildIconAction(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          CircleAvatar(
            radius: 24,
            child: Icon(icon, size: 24),
          ),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildRowAction(
      BuildContext context,
      IconData icon,
      String label,
      VoidCallback onTap, {
        Color? textColor,
        Color? iconColor,
      }) {
    return ListTile(
      leading: Icon(icon, color: iconColor ?? Theme.of(context).primaryColor),
      title: Text(label, style: TextStyle(color: textColor)),
      onTap: onTap,
    );
  }

  void _handleLeaveGroup(BuildContext context, Group group) async {

    if (group.currentMember?.role == 'host') {
      _showAlertDialog(
        context,
        title: 'Cannot Leave Group',
        content:
        'You are the group host. Please transfer host privileges before leaving the group.',
      );
      return;
    }
    final hasUnpaidFund = group.fundings.any((funding) =>
        funding.unpaid!
            .any((unpaidMember) => unpaidMember.userId == userId));

    if (hasUnpaidFund) {
      _showAlertDialog(
        context,
        title: 'Cannot Leave Group',
        content:
        'You have unpaid contributions. Please settle your balance before leaving or notify the group host.',
      );
      return;
    }

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm Leave Group'),
        content:
        const Text('Are you sure you want to leave this group?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              await _leaveGroup(context, group);
              Navigator.of(dialogContext).pop();
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }

  void _handleDisbandGroup(BuildContext context, Group group) async {
    if (group.currentMember?.role != 'host') {
      _showAlertDialog(
        context,
        title: 'Permission Denied',
        content: 'Chỉ trưởng nhóm mới có quyền giải tán nhóm.',
      );
      return;
    }

    final hasUnpaidDebts = group.fundings.any((funding) {
      final hasOngoing = funding.status == "ongoing";
      final hasUnpaid = funding.unpaid != null && funding.unpaid!.isNotEmpty;
      return hasOngoing || hasUnpaid;
    });

    final isAccountingCompleted = group.incomeExpenses.any((expense) =>
    expense.status == 'unpaid');
    if (isAccountingCompleted || hasUnpaidDebts) {
      _showAlertDialog(
        context,
        title: 'Không thể giải tán nhóm',
        content: 'Không thể giải tán nhóm khi chưa hoàn tất hạch toán hoặc còn nợ.',
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Xác nhận giải tán nhóm'),
        content: const Text(
          'Giải tán nhóm sẽ xoá toàn bộ dữ liệu nhóm. Bạn có chắc chắn?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Huỷ'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      await Provider.of<GroupProvider>(context, listen: false)
          .disbandGroupApi(group.id);

      Navigator.of(context).pop();


      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Nhóm "${group.name}" đã được giải tán.')),
      );

      Navigator.of(context).pop(true); // Pop screen
    } catch (e) {
      Navigator.of(context).pop(); // Close loading
      _showAlertDialog(
        context,
        title: 'Lỗi',
        content: 'Không thể giải tán nhóm. Vui lòng thử lại sau.',
      );
    }
  }

  void _showAlertDialog(BuildContext context,
      {required String title, required String content}) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            child: const Text('Close'),
            onPressed: () => Navigator.of(context).pop(),
          )
        ],
      ),
    );
  }

  Future<void> _leaveGroup(BuildContext context, Group group) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    await Provider.of<GroupProvider>(context, listen: false).leaveGroupApi(group.id); // Simulate API

    Navigator.of(context).pop(); // Close loading

    // Show confirmation
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('You have successfully left the group.')),
    );

    Navigator.of(context).pop(true); // Return result
  }
}