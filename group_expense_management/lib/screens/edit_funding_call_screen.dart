import 'package:flutter/material.dart';
import 'package:group_expense_management/models/funding_model.dart';
import 'package:group_expense_management/providers/funding_provider.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/group_model.dart';
import '../providers/group_provider.dart';
import '../widgets/custom_datetime.dart';
import '../widgets/custom_text_field.dart';

class EditFundingScreen extends StatefulWidget {
  final Group group;
  final Funding funding;

  const EditFundingScreen({
    Key? key,
    required this.group,
    required this.funding,
  }) : super(key: key);

  @override
  State<EditFundingScreen> createState() => _EditFundingScreenState();
}

class _EditFundingScreenState extends State<EditFundingScreen> {
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late TextEditingController _amountController;
  late TextEditingController _deadlineController;
  late TextEditingController _totalController;

  @override
  void initState() {
    super.initState();

    _titleController = TextEditingController(text: widget.funding.title);
    _descriptionController = TextEditingController(text: widget.funding.description ?? '');
    _amountController = TextEditingController(text: widget.funding.amountPerMember.toString());
    _totalController = TextEditingController(text: widget.funding.totalGoal.toString());
    _deadlineController = TextEditingController(
      text: DateFormat('yyyy-MM-dd').format(widget.funding.deadline!.toLocal()),
    );
  }

  void _updateFund() async {
    final deadline = DateTime.tryParse(_deadlineController.text);
    if (deadline == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid deadline date format')),
      );
      return;
    }

    final updatedFunding = Funding(
      id: widget.funding.id,
      title: _titleController.text,
      description: _descriptionController.text,
      amountPerMember: double.tryParse(_amountController.text) ?? 0,
      totalGoal: double.tryParse(_totalController.text) ?? 0,
      deadline: deadline.toUtc(),
      groupId: widget.group.id,
    );

    try {
      final provider = Provider.of<FundingProvider>(context, listen: false);
      // await provider.updateFunding(widget.group.id, updatedFunding);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.message)),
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
      appBar: AppBar(title: const Text("Edit Fund")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            CustomTextField(label: "Title", controller: _titleController),
            const SizedBox(height: 12),
            CustomTextField(label: "Description", controller: _descriptionController),
            const SizedBox(height: 12),
            CustomTextField(
              label: "Amount (per person)",
              controller: _amountController,
              keyboardType: TextInputType.number,
              onChanged: (context) {
                final amountPerPerson = double.tryParse(_amountController.text) ?? 0;
                final memberCount = groupProvider.groups[widget.group.id]?.memberInGroup.length ?? 1;
                setState(() {
                  _totalController.text = (amountPerPerson * memberCount).toStringAsFixed(2);
                });
              },
            ),
            const SizedBox(height: 12),
            CustomDateTimeField(label: "Deadline", controller: _deadlineController),
            const SizedBox(height: 12),
            CustomTextField(
              label: "Total Goal",
              controller: _totalController,
              keyboardType: TextInputType.number,
              // enabled: false, // calculated automatically
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _updateFund,
              icon: Icon(Icons.save),
              label: const Text("Save Changes", style: TextStyle(fontSize: 16)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orangeAccent,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
