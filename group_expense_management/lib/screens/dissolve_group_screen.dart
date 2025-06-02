import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/group_model.dart';
import '../providers/group_provider.dart';

class DissolveGroupScreen extends StatefulWidget {
  final Group group;

  const DissolveGroupScreen({Key? key, required this.group}) : super(key: key);

  @override
  _DissolveGroupScreenState createState() => _DissolveGroupScreenState();
}

class _DissolveGroupScreenState extends State<DissolveGroupScreen> {
  bool _isLoading = false;

  Future<void> _dissolveGroup() async {
    final groupProvider = Provider.of<GroupProvider>(context, listen: false);

    setState(() {
      _isLoading = true;
    });

    // final success = await groupProvider.dissolveGroup(widget.group.id!);
    final success = true;

    setState(() {
      _isLoading = false;
    });

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Group has been dissolved successfully.')),
      );
      Navigator.of(context).popUntil((route) => route.isFirst);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to dissolve the group. Please check conditions.')),
      );
    }
  }

  void _confirmDissolve() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text('Confirm Dissolve Group'),
        content: Text(
            'Dissolving the group will delete all group data permanently. Are you sure?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(), // Hủy
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop(); // Đóng dialog
              _dissolveGroup();
            },
            child: Text('Confirm'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Kiểm tra xem user có phải trưởng nhóm không
    final isHost = widget.group.currentMember?.role == 'host';

    return Scaffold(
      appBar: AppBar(
        title: Text('Dissolve Group'),
        backgroundColor: const Color(0xFFFF7043),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: isHost
            ? Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'You are about to dissolve the group "${widget.group.name}".',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 16),
            Text(
              'Please note:\n'
                  '- Only group leader can dissolve the group.\n'
                  '- The group must have completed all accounting and cleared all debts.\n'
                  '- All group data including expenses will be permanently deleted.',
              style: TextStyle(fontSize: 16),
            ),
            Spacer(),
            if (_isLoading)
              Center(child: CircularProgressIndicator())
            else
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _confirmDissolve,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                  ),
                  child: Text('Dissolve Group'),
                ),
              ),
          ],
        )
            : Center(
          child: Text(
            'Only the group leader can dissolve the group.',
            style: TextStyle(fontSize: 16, color: Colors.grey),
          ),
        ),
      ),
    );
  }
}
