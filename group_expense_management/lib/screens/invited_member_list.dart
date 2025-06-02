import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/group_provider.dart';
import '../models/group_member_model.dart';

class InvitedMemberList extends StatelessWidget {
  final int groupId;

  const InvitedMemberList({super.key, required this.groupId});

  @override
  Widget build(BuildContext context) {
    return Consumer<GroupProvider>(
      builder: (context, groupProvider, child) {
        final group = groupProvider.groups[groupId];
        if (group == null) {
          return const Center(child: Text("Group not exist"));
        }

        final invitedMembers = group.members
            .where((m) => m.status == 'invited' || m.status == 'rejected')
            .toList();

        if (invitedMembers.isEmpty) {
          return const Center(child: Text("No invited members."));
        }

        return ListView.builder(
          itemCount: invitedMembers.length,
          itemBuilder: (context, index) {
            final member = invitedMembers[index];
            final userName = member.user?.userName ?? "Unknown";

            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person_outline)),
                title: Text(userName),
                subtitle: Text(
                  member.status == 'invited' ? "Status: Pending" : "Status: Rejected",
                  style: TextStyle(
                    color: member.status == 'invited' ? Colors.orange : Colors.red,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                trailing: member.status == 'invited'
                    ? IconButton(
                  icon: const Icon(Icons.cancel, color: Colors.red),
                  tooltip: "Cancel Invitation",
                  onPressed: () {
                    _showCancelDialog(context, groupId, member);
                  },
                )
                    : null,
              ),
            );
          },
        );
      },
    );
  }

  void _showCancelDialog(BuildContext context, int groupId, GroupMember member) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Cancel Invitation"),
        content: Text("Do you want to cancel the invitation for '${member.user?.userName ?? 'Unknown'}'?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text("No"),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Provider.of<GroupProvider>(context, listen: false)
                  .removeMember(groupId: groupId, userId: member.userId);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text("Invitation for '${member.user?.userName ?? 'Unknown'}' has been canceled.")),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Yes"),
          ),
        ],
      ),
    );
  }
}
