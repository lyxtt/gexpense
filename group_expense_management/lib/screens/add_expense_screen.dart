import 'dart:io';
import 'package:flutter/material.dart';
import 'package:group_expense_management/helpers/image_picker_helper.dart';
import 'package:group_expense_management/models/group_model.dart';
import 'package:group_expense_management/widgets/custom_datetime.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../models/category_model.dart';
import '../models/expense_model.dart';
import '../models/group_member_model.dart';
import '../providers/expense_provider.dart';
import '../providers/group_provider.dart';
import '../widgets/custom_dropdown.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/image_picker_box_widget.dart';
import 'add_category_screen.dart';


class AddExpenseScreen extends StatefulWidget {
  final int groupId;
  const AddExpenseScreen({super.key, required this.groupId});

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _datePaidController = TextEditingController();
  String _type = 'expense';
  Category? _selectedCategory;
  GroupMember? _selectedMember;

  File? _billImage;

  Future<void> _pickImage() async {
    final picker = await showImageSourcePicker(context: context);
    if (picker != null) {
      setState(() {
        _billImage = picker;
      });
    }
  }

  void _saveExpense() async{
    // final status = _type == 'sponsor'
    //     ? 'sponsored'
    //     : (_selectedMember?.role == 'host' ? 'settled' : 'unsettled');
    final expense = IncomeExpense(
      title: _titleController.text,
      amount: double.tryParse(_amountController.text) ?? 0,
      spentAt: DateTime.parse(_datePaidController.text),
      type: _type,
      memberId: _selectedMember?.id,
      groupId: _selectedMember?.groupId,
      userId: _selectedMember?.userId,
      categoryId: _selectedCategory?.id,
      status: _type == 'sponsor' ? 'sponsored': 'unpaid' ,
      billImg: null,
    );
    try {
      print("try to create expense");
      var expenseProvider = Provider.of<ExpenseProvider>(context, listen: false);
      await expenseProvider.createExpense(widget.groupId, expense, _billImage);

      ScaffoldMessenger.of(context).showSnackBar(
         SnackBar(content: Text(expenseProvider.message)),
      );

      Navigator.of(context).pop();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<GroupProvider>(context, listen: false)
          .fetchAllCategories(widget.groupId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final groups = Provider.of<GroupProvider>(context).groups;
    _selectedMember ??= groups[widget]?.currentMember;
    _selectedCategory ??= groups[widget]?.categories[0];
    return Consumer<ExpenseProvider>(
      builder: (context, expenseProvider, child) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Add Expense'),
            backgroundColor: const Color(0xFFFF7043),
          ),
          body: Padding(
            padding: const EdgeInsets.all(16.0),
            child: ListView(
              children: [
                const SizedBox(height: 12),
                CustomTextField(label: "Title", controller: _titleController),
                const SizedBox(height: 12),
                CustomTextField(label: "Amount", controller: _amountController, keyboardType: TextInputType.number),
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
                        builder: (context) =>
                            AddCategoryScreen(groupId: groups[widget.groupId]!.id),
                      ),
                    );
                  },
                  child: const Text('Add New Category'),
                ),
                const SizedBox(height: 12),
                Text('Bill Image', style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ImagePickerBox(
                  selectedImage: _billImage,
                  onTap: _pickImage,
                ),
                const SizedBox(height: 24),
                expenseProvider.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : ElevatedButton(
                  onPressed: _saveExpense,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text('Save', style: TextStyle(fontSize: 16)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
