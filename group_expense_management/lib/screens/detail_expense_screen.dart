import 'package:flutter/material.dart';
import 'package:group_expense_management/providers/expense_provider.dart';
import 'package:group_expense_management/screens/edit_expense_screen.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/expense_model.dart';

class DetailExpenseScreen extends StatefulWidget {
  final IncomeExpense incomeExpense;
  const DetailExpenseScreen({super.key, required this.incomeExpense});

  @override
  State<DetailExpenseScreen> createState() => _DetailExpenseScreenState();
}

class _DetailExpenseScreenState extends State<DetailExpenseScreen> {
  @override
  Widget build(BuildContext context) {
    final isIncome = widget.incomeExpense.type.toLowerCase() == 'income';

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
        title: Text('${isIncome ? 'Income' : 'Expense'} Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => EditExpenseScreen(groupId: widget.incomeExpense.groupId!, expense: widget.incomeExpense),));
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete),
              onPressed: () async {
                final isConfirmed = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Confirm Deletion'),
                    content: Text('Are you sure you want to delete this ${isIncome ? 'income' : 'expense'} entry?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        child: const Text('Cancel'),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.deepOrange),
                        onPressed: () => Navigator.of(context).pop(true),
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                );

                if (isConfirmed == true) {

                  final rootContext = Navigator.of(context).context;
                  await Provider.of<ExpenseProvider>(context, listen: false).deleteExpense(widget.incomeExpense.groupId!, widget.incomeExpense.id!);
                  ScaffoldMessenger.of(rootContext).showSnackBar(
                    SnackBar(content: Text('${isIncome ? 'Income' : 'Expense'} deleted.')),
                  );

                  Navigator.pop(rootContext);
                }
              },
          ),
        ],
      ),
        body: Container(
          color: const Color(0xFFFFF7F0), // Nền vàng nhạt
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                color: Colors.white,
                elevation: 0,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Row: Type and Date
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            isIncome ? 'Income' : 'Expense',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: isIncome ? Colors.green : Colors.redAccent,
                            ),
                          ),
                          Text(
                            DateFormat('yyyy-MM-dd – kk:mm').format(widget.incomeExpense.spentAt!),
                            style: const TextStyle(fontSize: 14, color: Colors.black54),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Title
                    Row(
                      children: [
                        const Icon(Icons.description, color: Colors.deepOrange),
                        const SizedBox(width: 8),
                        Text(
                          widget.incomeExpense.title,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                      const SizedBox(height: 12),

                      // Amount
                      Text(
                        '${widget.incomeExpense.amount.toStringAsFixed(2)} đ',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),

                      const SizedBox(height: 12),
                      const Divider(thickness: 1.2),

                      // Paid by
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.person, color: Colors.deepOrange),
                          const SizedBox(width: 8),
                          Text(
                            'Paid by: ${widget.incomeExpense.member!.userName}',
                            style: const TextStyle(fontSize: 16),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Bill Image (outside Card)
              if (widget.incomeExpense.billImg != null && widget.incomeExpense.billImg!.isNotEmpty) ...[
                const SizedBox(height: 20),
                const Text(
                  'Bill Image',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    widget.incomeExpense.billImg!,
                    fit: BoxFit.cover,
                    height: 200,
                    width: double.infinity,
                    errorBuilder: (context, error, stackTrace) =>
                    const Text('Failed to load image'),
                  ),
                ),
              ]
            ],
          ),
        ),
    );
  }
}
