import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/funding_model.dart';
import '../models/group_model.dart';
import '../providers/funding_provider.dart';
import '../providers/group_provider.dart';
import '../widgets/custom_datetime.dart';
import '../widgets/custom_text_field.dart';

class EditCallForFundScreen extends StatefulWidget {
  final Group group;
  final Funding funding;

  const EditCallForFundScreen({
    super.key,
    required this.group,
    required this.funding,
  });

  @override
  State<EditCallForFundScreen> createState() => _EditCallForFundScreenState();
}

class _EditCallForFundScreenState extends State<EditCallForFundScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _deadlineController;

  @override
  void initState() {
    super.initState();
    final funding = widget.funding;

    _titleController = TextEditingController(text: funding.title);
    _descriptionController = TextEditingController(text: funding.description);
    _deadlineController = TextEditingController(
      text: DateFormat('yyyy-MM-dd').format(funding.deadline!.toLocal()),
    );
  }

  void _updateFundCall() async {
    final deadline = DateTime.tryParse(_deadlineController.text);
    if (deadline == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid deadline date format')),
      );
      return;
    }

    final updatedFunding = Funding(
      id: widget.funding.id!,
      title: _titleController.text,
      groupId: widget.group.id,
      description: _descriptionController.text,
      amountPerMember: widget.funding.amountPerMember,
      totalGoal: widget.funding.totalGoal,
      deadline: deadline.toUtc(),
    );

    try {
      final fundingProvider = Provider.of<FundingProvider>(context, listen: false);
      await fundingProvider.updateFunding(widget.group.id, updatedFunding);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(fundingProvider.message)),
      );
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error updating fund')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final groupProvider = Provider.of<GroupProvider>(context, listen: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Edit Fund Call"),
        backgroundColor: const Color(0xFFFF7043),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            CustomTextField(label: "Title", controller: _titleController),
            const SizedBox(height: 12),
            CustomTextField(label: "Description", controller: _descriptionController),
            const SizedBox(height: 12),
            const SizedBox(height: 12),
            CustomDateTimeField(label: "Deadline", controller: _deadlineController),
            const SizedBox(height: 12),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _updateFundCall,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text("Update", style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}
