import 'package:flutter/material.dart';
import 'package:group_expense_management/widgets/avatar_widget.dart';
import 'package:provider/provider.dart';
import '../../providers/group_provider.dart';
import '../models/user_model.dart';

class AddMemberScreen extends StatefulWidget {
  final int groupId;

  const AddMemberScreen({Key? key, required this.groupId}) : super(key: key);

  @override
  State<AddMemberScreen> createState() => _AddMemberScreenState();
}

class _AddMemberScreenState extends State<AddMemberScreen> {
  List<UserModel> _allUsers = [];
  Set<UserModel> _selectedUsers = {};

  @override
  void initState() {
    super.initState();
    _fetchUsers();
  }

  Future<void> _fetchUsers() async {
    final provider = await Provider.of<GroupProvider>(context, listen: false);

    final usersNotInGroup = await provider.fetchAllUsersNotInGroup(widget.groupId);
    setState(() {
      _allUsers = usersNotInGroup;
    });
  }

  void _toggleSelection(UserModel user) {
    setState(() {
      if (_selectedUsers.contains(user)) {
        _selectedUsers.remove(user);
      } else {
        _selectedUsers.add(user);
      }
    });
  }

  void _removeSelectedUser(UserModel user) {
    setState(() {
      _selectedUsers.remove(user);
    });
  }

  void _submitSelectedUsers() async {
    final groupProvider = Provider.of<GroupProvider>(context, listen: false);
    final rootContext = Navigator.of(context).context;
    for (final user in _selectedUsers) {
      await groupProvider.addMember(widget.groupId, user.id, 'member');
    }

    ScaffoldMessenger.of(rootContext).showSnackBar(
      SnackBar(content: Text('Đã thêm ${_selectedUsers.length} thành viên')),
    );

    Navigator.of(rootContext).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Thêm thành viên'),
        backgroundColor: const Color(0xFFFF7043),
      ),
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 100), // chừa chỗ cho footer
            child: ListView.builder(
              itemCount: _allUsers.length,
              itemBuilder: (context, index) {
                final user = _allUsers[index];
                final isSelected = _selectedUsers.contains(user);
                return ListTile(
                  leading: AvatarWidget(
                    imageUrl: user.avatar,
                    fallbackChild: Icon(Icons.person),
                  ),
                  title: Text(user.userName),
                  subtitle: Text(user.email),
                  trailing: Checkbox(
                    value: isSelected,
                    onChanged: (_) => _toggleSelection(user),
                  ),
                  onTap: () => _toggleSelection(user),
                );
              },
            ),
          ),
          // Footer hiển thị avatar đã chọn
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              height: 150,
              color: Colors.grey.shade100,
              padding: EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: _selectedUsers.map((user) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Stack(
                            children: [
                              Column(
                                children: [
                                  AvatarWidget(
                                    imageUrl: user.avatar,
                                    fallbackChild: Icon(Icons.person),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    user.userName,
                                    style: TextStyle(fontSize: 12),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                              Positioned(
                                right: 0,
                                top: 0,
                                child: GestureDetector(
                                  onTap: () => _removeSelectedUser(user),
                                  child: CircleAvatar(
                                    radius: 10,
                                    backgroundColor: Colors.red,
                                    child: Icon(Icons.close, size: 12, color: Colors.white),
                                  ),
                                ),
                              )
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  SizedBox(height: 8),
                  ElevatedButton(
                    onPressed:
                    _selectedUsers.isNotEmpty ? _submitSelectedUsers : null,
                    style: ElevatedButton.styleFrom(minimumSize: Size(double.infinity, 44)),
                    child: Text('Thêm ${_selectedUsers.length} thành viên'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
