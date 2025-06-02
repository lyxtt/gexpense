import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/group_member_model.dart';
import '../providers/group_provider.dart';
import '../services/secure_storage_service.dart';
import '../widgets/avatar_widget.dart';

class GroupMemberList extends StatefulWidget {
  final int groupId;
  final void Function(GroupMember member)? onMessage;
  final void Function(GroupMember member)? onRemove;
  final void Function(GroupMember member)? onPromote;

  const GroupMemberList({
    super.key,
    required this.groupId,
    this.onMessage,
    this.onRemove,
    this.onPromote,
  });

  @override
  State<GroupMemberList> createState() => _GroupMemberListState();
}

class _GroupMemberListState extends State<GroupMemberList> {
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
      builder: (context, groupProvider, child) {
        final group = groupProvider.groups[widget.groupId];

        if (group == null) {
          return const Center(child: Text("Nhóm không tồn tại"));
        }

        final memberList = group.memberInGroup;

        return ListView.builder(
          itemCount: memberList.length,
          itemBuilder: (context, index) {
            final member = memberList[index];
            final isCurrentUser = member.userId == userId;

            return ListTile(
              leading: AvatarWidget(
                imageUrl: member.user?.avatar,
                fallbackChild: const Icon(Icons.person),
              ),
              title: Text(isCurrentUser ? "Bạn" : (member.user?.userName ?? "")),
              subtitle: Text(member.role ?? ""),
              trailing: isCurrentUser
                  ? null
                  : PopupMenuButton<String>(
                onSelected: (value) {
                  switch (value) {
                    case 'message':
                      widget.onMessage?.call(member);
                      break;
                    case 'remove':
                      widget.onRemove?.call(member);
                      break;
                    case 'promote':
                      widget.onPromote?.call(member);
                      break;
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'message',
                    child: Text("Nhắn tin"),
                  ),
                  const PopupMenuItem(
                    value: 'remove',
                    child: Text('Xoá khỏi nhóm'),
                  ),
                  if (group.currentMember?.role == 'host')
                    const PopupMenuItem(
                      value: 'promote',
                      child: Text('Bổ nhiệm trưởng nhóm'),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
