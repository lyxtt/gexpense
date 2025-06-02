import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../helpers/image_picker_helper.dart';
import '../models/category_model.dart';
import '../models/expense_model.dart';
import '../models/group_member_model.dart';
import '../providers/expense_provider.dart';
import '../providers/group_provider.dart';
import '../widgets/custom_datetime.dart';
import '../widgets/custom_dropdown.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/image_picker_box_widget.dart';
import 'add_category_screen.dart';

class EditExpenseScreen extends StatefulWidget {
  final int groupId;
  final IncomeExpense expense;

  const EditExpenseScreen({super.key, required this.groupId, required this.expense});

  @override
  State<EditExpenseScreen> createState() => _EditExpenseScreenState();
}

class _EditExpenseScreenState extends State<EditExpenseScreen> {
  late TextEditingController _amountController;
  late TextEditingController _titleController;
  late TextEditingController _datePaidController;

  late String _type;
  Category? _selectedCategory;
  GroupMember? _selectedMember;

  File? _newBillImage;

  @override
  void initState() {
    super.initState();

    _amountController = TextEditingController(text: widget.expense.amount.toString());
    _titleController = TextEditingController(text: widget.expense.title);
    _datePaidController = TextEditingController(text: widget.expense.spentAt?.toIso8601String().split('T').first);

    _type = widget.expense.type ?? 'expense';

    final groups = Provider.of<GroupProvider>(context, listen: false).groups;
    var members = groups[widget.groupId]!.memberInGroup;
    _selectedMember = members.firstWhere((m) => m.id == widget.expense.memberId, orElse: () => members.first);
    var categories = groups[widget.groupId]!.categories;
    _selectedCategory = categories.firstWhere((c) => c.id == widget.expense.categoryId, orElse: () => categories.first);
  }

  Future<void> _pickImage() async {
    final picker = await showImageSourcePicker(context: context);
    if (picker != null) {
      setState(() {
        _newBillImage = picker;
      });
    }
  }


  void _updateExpense() async {
    final updatedExpense = IncomeExpense(
      id: widget.expense.id,
      title: _titleController.text,
      amount: double.tryParse(_amountController.text) ?? 0,
      spentAt: DateTime.parse(_datePaidController.text),
      type: _type,
      memberId: _selectedMember?.id,
      groupId: _selectedMember?.groupId,
      userId: _selectedMember?.userId,
      categoryId: _selectedCategory?.id,
      status: widget.expense.status ?? "unpaid",
      billImg: widget.expense.billImg,
    );

    try {
      var expenseProvider = Provider.of<ExpenseProvider>(context, listen: false);
      await expenseProvider.updateExpense(widget.groupId, updatedExpense, _newBillImage);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(expenseProvider.message)),
      );

      Navigator.of(context).pop();
      Navigator.of(context).pop();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final groups = Provider.of<GroupProvider>(context).groups;

    return Scaffold(
      appBar: AppBar(
          title: const Text('Edit Expense'),
        backgroundColor: const Color(0xFFFF7043),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView(
          children: [
            const SizedBox(height: 12),
            CustomTextField(label: "Amount", controller: _amountController),
            const SizedBox(height: 12),
            CustomTextField(label: "Title", controller: _titleController),
            const SizedBox(height: 12),
            CustomDropdown<GroupMember>(
              label: 'Paid by',
              value: _selectedMember,
              items: groups[widget.groupId]!.memberInGroup
                  .map((user) => DropdownMenuItem(
                value: user,
                child: Text(user.user!.userName),
              ))
                  .toList(),
              onChanged: (value) {
                setState(() {
                  _selectedMember = value;
                });
              },
            ),
            const SizedBox(height: 12),
            CustomDateTimeField(label: "Date paid", controller: _datePaidController),
            const SizedBox(height: 12),
            CustomDropdown<String>(
              label: 'Type',
              value: _type,
              items: const [
                DropdownMenuItem(value: 'expense', child: Text('Expense')),
                DropdownMenuItem(value: 'sponsor', child: Text('Sponsor')),
              ],
              onChanged: (value) {
                setState(() {
                  _type = value!;
                });
              },
            ),
            const SizedBox(height: 12),
            CustomDropdown<Category>(
              label: 'Category',
              value: _selectedCategory,
              items: groups[widget.groupId]!.categories
                  .map((cat) => DropdownMenuItem<Category>(
                value: cat,
                child: Text(cat.name),
              ))
                  .toList(),
              onChanged: (value) {
                setState(() {
                  _selectedCategory = value;
                });
              },
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => AddCategoryScreen(groupId: widget.groupId),
                  ),
                );
              },
              child: const Text('Add New Category'),
            ),
            const SizedBox(height: 12),

            Text('Bill Image', style: const TextStyle(fontWeight: FontWeight.bold)),
            ImagePickerBox(
              selectedImage: _newBillImage,
              oldImage: widget.expense.billImg,
              onTap: _pickImage,
            ),

            // const SizedBox(height: 8),
            // _newBillImage != null
            //     ? Image.file(_newBillImage!, height: 200)
            //     : (widget.expense.billImg != null
            //     ? Image.network(widget.expense.billImg!, height: 200)
            //     : const Text('No image selected')),
            // TextButton.icon(
            //   icon: const Icon(Icons.image),
            //   label: const Text('Change Image'),
            //   onPressed: _pickImage,
            // ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _updateExpense,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('Update', style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}