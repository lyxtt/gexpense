import 'package:flutter/material.dart';
import 'package:group_expense_management/models/category_model.dart';
import 'package:group_expense_management/models/group_member_model.dart';
import 'package:group_expense_management/providers/group_provider.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class ExpenseFilterWidget extends StatefulWidget {
  final int groupId;
  final Function(DateTimeRange?, String?, String?) onFilterApplied;
  const ExpenseFilterWidget({super.key, required this.groupId, required this.onFilterApplied});

  @override
  State<ExpenseFilterWidget> createState() => _ExpenseFilterWidgetState();
}

class _ExpenseFilterWidgetState extends State<ExpenseFilterWidget> {
  DateTimeRange? selectedRange;
  String? selectedCategory;
  String? selectedUserId;

  @override
  Widget build(BuildContext context) {
    final group = Provider.of<GroupProvider>(context, listen: false).groups[widget.groupId];
    if(group == null){
      return const Text("Group not found");
    }
    List<Category> categories = group.categories;
    List<GroupMember> members = group.memberInGroup;

    return Column(
      children: [
        // Thời gian
        Row(
          children: [
            ElevatedButton(
              onPressed: () async {
                final picked = await showDateRangePicker(
                  context: context,
                  firstDate: DateTime(2023),
                  lastDate: DateTime.now(),
                );
                if (picked != null) setState(() => selectedRange = picked);
              },
              child: const Text('Chọn khoảng thời gian'),
            ),
            if (selectedRange != null)
              Text("${DateFormat('dd/MM').format(selectedRange!.start)} - ${DateFormat('dd/MM').format(selectedRange!.end)}"),
          ],
        ),
        const SizedBox(height: 10),
        // Danh mục
        DropdownButton<String>(
          hint: const Text("Chọn danh mục"),
          value: selectedCategory,
          isExpanded: true,
          items: categories.map((c) => DropdownMenuItem(value: c.name, child: Text(c.name))).toList(),
          onChanged: (v) => setState(() => selectedCategory = v),
        ),
        const SizedBox(height: 10),
        // Người chi
        DropdownButton<String>(
          hint: const Text("Chọn người chi"),
          value: selectedUserId,
          isExpanded: true,
          items: members.map((m) => DropdownMenuItem(value: m.userId, child: Text(m.userName ?? ""))).toList(),
          onChanged: (v) => setState(() => selectedUserId = v),
        ),
        const SizedBox(height: 10),
        ElevatedButton.icon(
          onPressed: () {
            widget.onFilterApplied(selectedRange, selectedCategory, selectedUserId);
          },
          icon: const Icon(Icons.search),
          label: const Text("Lọc dữ liệu"),
        ),
      ],
    );
  }
}
