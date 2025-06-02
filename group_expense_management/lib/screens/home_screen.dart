import 'package:flutter/material.dart';
import 'package:group_expense_management/providers/group_provider.dart';
import 'package:group_expense_management/screens/add_group_screen.dart';
import 'package:group_expense_management/screens/user_statistic_screen.dart';
import 'package:provider/provider.dart';
import 'group_entry_screen.dart';
import 'expense_home_screen.dart';
import 'notification_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  final List<Widget> _screens = [
    const ExpenseHomeScreen(),
    UserStatsScreen(),
    const GroupEntryScreen(), // placeholder for the middle button
    const NotificationScreen(),
    const ProfileScreen(),
  ];

  void _onItemTapped(int index) {
    if (index == 2) {
      _onAddPressed(); // open modal sheet
    } else {
      setState(() {
        _selectedIndex = index;
      });
    }
  }

  void _onAddPressed() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.group_add, color: Colors.orange),
              title: const Text('Create new group'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => AddGroupScreen()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.group, color: Colors.orange),
              title: const Text('Join group'),
              onTap: () async {
                final groupProvider = Provider.of<GroupProvider>(context, listen: false);
                final rootContext = Navigator.of(context).context;
                Navigator.pop(context);

                final TextEditingController codeController = TextEditingController();

                final result = await showDialog<String>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Join a Group'),
                    content: TextField(
                      controller: codeController,
                      decoration: const InputDecoration(
                        labelText: 'Enter group code',
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          final code = codeController.text.trim();
                          if (code.isNotEmpty) {
                            Navigator.pop(context, code);
                          }
                        },
                        child: const Text('Join'),
                      ),
                    ],
                  ),
                );

                if (result != null && result.isNotEmpty) {
                  final success = await groupProvider.joinGroupByCode(result);
                  if (success) {
                    ScaffoldMessenger.of(rootContext).showSnackBar(
                      const SnackBar(content: Text('Successfully joined the group')),
                    );
                  } else {
                    ScaffoldMessenger.of(rootContext).showSnackBar(
                      const SnackBar(content: Text('Failed to join group. Invalid code.')),
                    );
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    const Color highlightColor = Color(0xFFFF8C42);

    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: _screens[_selectedIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, -2),
            )
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: _onItemTapped,
          selectedItemColor: highlightColor,
          unselectedItemColor: Colors.grey[500],
          showUnselectedLabels: true,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.transparent,
          elevation: 0,
          items: [
            const BottomNavigationBarItem(
              icon: Icon(Icons.home),
              label: 'Home',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.chat_bubble_outline),
              label: 'Statistics',
            ),

            BottomNavigationBarItem(
              icon: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: highlightColor,
                  shape: BoxShape.rectangle,
                  borderRadius: BorderRadius.circular(10)
                ),
                child: const Icon(Icons.add, size: 30, color: Colors.white),
              ),
              label: '',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.notifications_none),
              label: 'Notifications',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
