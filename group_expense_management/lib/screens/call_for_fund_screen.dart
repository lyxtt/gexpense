import 'package:flutter/material.dart';
import 'package:group_expense_management/models/funding_model.dart';
import 'package:group_expense_management/providers/group_provider.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/group_model.dart';
import '../providers/funding_provider.dart';
import '../widgets/custom_datetime.dart';
import '../widgets/custom_text_field.dart';

class CallForFundScreen extends StatefulWidget {
  final Group group;
  const CallForFundScreen({super.key, required this.group});

  @override
  State<CallForFundScreen> createState() => _CallForFundScreenState();
}

class _CallForFundScreenState extends State<CallForFundScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _deadlineController = TextEditingController();
  final TextEditingController _totalController = TextEditingController();

  void _sendFundCall() async{
    final deadline = DateTime.tryParse(_deadlineController.text);
    if (deadline == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid deadline date format')),
      );
      return;
    }
    final funding = Funding(
      title: _titleController.text,
      description: _descriptionController.text,
      amountPerMember: double.tryParse(_amountController.text) ?? 0,
      totalGoal: double.tryParse(_totalController.text) ?? 0,
      deadline: deadline.toUtc(),
      groupId: widget.group.id,
    );

    try {
      final fundingProvider = Provider.of<FundingProvider>(context, listen: false);
      await fundingProvider.createFunding(widget.group.id, funding);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(fundingProvider.message)),
      );
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error creating fund')),
      );
    }
  }
  @override
  void initState() {
    super.initState();

    final defaultDeadline = DateTime.now().add(const Duration(days: 7));
    final formattedDate = DateFormat('yyyy-MM-dd').format(defaultDeadline); // or your preferred format
    _deadlineController.text = formattedDate;
  }
  @override
  Widget build(BuildContext context) {

    final groupProvider = Provider.of<GroupProvider>(context, listen: false);
    return Scaffold(
      appBar: AppBar(
          title: const Text("Call for Fund"),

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
            CustomTextField(label: "Amount (per person)", controller: _amountController, keyboardType: TextInputType.number, onChanged: (context){
              final amountPerPerson = double.tryParse(_amountController.text) ?? 0;
              final memberCount = groupProvider.groups[widget.group.id]!.memberInGroup.length;
              print("value changed ${_totalController.text}");
              setState(() {

                _totalController.text = (amountPerPerson * memberCount).toString();
              });
            }),
            const SizedBox(height: 12),
            CustomDateTimeField(label: "Deadline", controller: _deadlineController),
            const SizedBox(height: 12),
            CustomTextField(label: "Total Goal", controller: _totalController, keyboardType: TextInputType.number,),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _sendFundCall,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text("Send", style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}
