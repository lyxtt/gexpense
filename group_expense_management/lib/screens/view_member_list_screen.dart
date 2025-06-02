import 'package:flutter/material.dart';
import 'package:group_expense_management/providers/group_provider.dart';
import 'package:group_expense_management/screens/chat_screen.dart';
import 'package:provider/provider.dart';

import '../models/group_model.dart';
import '../widgets/confirm_dialog.dart';
import 'group_member_list.dart';
import 'invited_member_list.dart';

class ViewMembersListScreen extends StatelessWidget {
  Group group;
  ViewMembersListScreen({super.key, required this.group});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Group Members"),
          backgroundColor: const Color(0xFFFF7043),
          bottom: const TabBar(
            tabs: [
              Tab(text: "Members"),
              Tab(text: "Invited"),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            GroupMemberList(
              groupId: group.id,
              onMessage: (member) {
                Navigator.push(context, MaterialPageRoute(builder: (context) => ChatScreen(type: "direct", directReceiverId: member.userId,),));
              },
              onPromote: (member) async{

                final rootContext = Navigator.of(context).context;
                final success = await Provider.of<GroupProvider>(context, listen: false).transferHost(
                  groupId: member.groupId!,
                  userId: member.userId!
                );

                if (success) {
                  ScaffoldMessenger.of(rootContext).showSnackBar(
                    const SnackBar(content: Text('Group leader promoted successfully')),
                  );
                } else {
                  ScaffoldMessenger.of(rootContext).showSnackBar(
                    const SnackBar(content: Text('Failed to update the role')),
                  );
                }
              },
              onRemove: (member) async{
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (BuildContext context) {
                    return ConfirmDialog(
                      title: "Confirm Remove ${member.user?.userName ?? "This Member"}",
                      content: "This member will no longer see this group.",
                      cancelText: "No",
                      confirmText: "Yes",
                      onCancel: () async {

                      },
                      onConfirm: () async {

                        final rootContext = Navigator.of(context).context;
                        final success = await Provider.of<GroupProvider>(context, listen: false).removeMember(
                            groupId: member.groupId!,
                            userId: member.userId!
                        );
                        if (success) {
                          ScaffoldMessenger.of(rootContext).showSnackBar(
                            const SnackBar(content: Text('Removed member successfully')),
                          );
                        } else {
                          ScaffoldMessenger.of(rootContext).showSnackBar(
                            const SnackBar(content: Text('Failed to remove member')),
                          );
                        }
                      },
                    );
                  },
                );

              },
            ),
            InvitedMemberList(groupId: group.id),
          ],
        ),
      ),
    );
  }
}




