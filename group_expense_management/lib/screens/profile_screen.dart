import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:group_expense_management/screens/edit_profile_screen.dart';
import 'package:group_expense_management/screens/reset_password_screen.dart';
import 'package:group_expense_management/widgets/avatar_widget.dart';
import 'package:provider/provider.dart';
import 'package:group_expense_management/providers/auth_provider.dart';
import 'package:group_expense_management/screens/login_screen.dart';
import 'package:group_expense_management/models/user_model.dart';

import '../providers/group_provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<UserModel?> _userFuture;

  @override
  void initState() {
    super.initState();
    _userFuture = _loadUser();
  }

  Future<UserModel?> _loadUser() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    return await authProvider.getCurrentLoggedInUser();
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF7F0),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: FutureBuilder<UserModel?>(
            future: _userFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final user = snapshot.data;

              if (user == null) {
                return const Center(child: Text("Failed to load user data."));
              }

              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Profile',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFFF8C42),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Profile Info
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          AvatarWidget(
                            radius: 40,
                            imageUrl: user.avatar,
                            fallbackAsset: 'assets/images/avatar_placeholder.png',
                            backgroundColor: Colors.grey[200],
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user.userName,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFFFF8C42),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  user.email,
                                  style: TextStyle(
                                    color: Colors.grey.shade700,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () {
                              Navigator.push(context, MaterialPageRoute(builder: (context) => EditProfileScreen(user: user,),));
                            },
                            icon: const Icon(Icons.edit, color: Color(0xFFFF8C42)),
                          ),
                        ],
                      ),
                    ),

                    // const SizedBox(height: 32),
                    // const Text(
                    //   'Settings',
                    //   style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
                    // ),
                    // const SizedBox(height: 10),
                    // _buildTile(Icons.attach_money, 'Currency', () {}),

                    const SizedBox(height: 28),
                    const Text(
                      'Account',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
                    ),
                    const SizedBox(height: 10),
                    _buildTile(Icons.lock_outline, 'Change Password', () {
                      Navigator.push(context, MaterialPageRoute(builder: (context) => ResetPasswordScreen(),));
                    }),
                    _buildTile(Icons.delete_outline, 'Delete Account', () {_confirmDeleteAccount(user);}),
                    _buildTile(Icons.logout, 'Logout', _logout, trailing: false),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }
  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Confirm Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Logout')),
        ],
      ),
    );

    if (confirm == true) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      await authProvider.logout();

      Navigator.pushReplacementNamed(context, '/login');

    }
  }

  Future<void> _confirmDeleteAccount(UserModel user) async {
    final groupProvider = Provider.of<GroupProvider>(context, listen: false);
    final groups = groupProvider.groups;

    final isHost = groups.values.any((g) => g.currentMember?.role == 'host');
    if (isHost) {
      _showError("Bạn đang là trưởng nhóm. Vui lòng chuyển quyền hoặc rời nhóm trước khi xóa tài khoản.");
      return;
    }

    final isInDebt = groups.values.any((g) {
      return g.fundings.any((f) => f.unpaid.any((u) => u.id == user.id));
    });
    if (isInDebt) {
      _showError("Bạn vẫn còn nợ trong các nhóm. Vui lòng thanh toán trước khi xóa tài khoản.");
      return;
    }

    final hasUnsettled = groups.values.any((g) => g.expenseUnsettle.isNotEmpty);
    if (hasUnsettled) {
      _showError("Bạn chưa hoàn tất hạch toán trong một hoặc nhiều nhóm. Vui lòng hoàn thành trước khi tiếp tục.");
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Xác nhận xóa tài khoản'),
        content: const Text('Bạn có chắc chắn muốn xóa tài khoản? Hành động này không thể hoàn tác.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Hủy')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Xóa')),
        ],
      ),
    );

    if (confirmed == true) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final success = await authProvider.deleteUser();
      if (success) {

        await Provider.of<AuthProvider>(context, listen: false).logout();
        context.go('/login');
        _showSuccess("Xóa tài khoản thành công.");
      } else {
        _showError("Có lỗi xảy ra. Vui lòng thử lại sau.");
      }
    }
  }


  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }
  Widget _buildTile(IconData icon, String label, VoidCallback onTap, {bool trailing = true}) {
    return Column(
      children: [
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 0),
          leading: Icon(icon, color: const Color(0xFFFF8C42)),
          title: Text(label),
          trailing: trailing
              ? const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFFFF8C42))
              : null,
          onTap: onTap,
        ),
        const Divider(height: 1),
      ],
    );
  }
}
