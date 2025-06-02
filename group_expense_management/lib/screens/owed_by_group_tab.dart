import 'package:flutter/material.dart';
import 'package:group_expense_management/providers/expense_provider.dart';
import 'package:intl/intl.dart';

import 'package:provider/provider.dart';

import '../models/group_model.dart';
import '../providers/group_provider.dart';

class OwedByGroupTab extends StatefulWidget {
  final int groupId;
  const OwedByGroupTab({super.key, required this.groupId});

  @override
  State<OwedByGroupTab> createState() => _OwedByGroupTabState();
}

class _OwedByGroupTabState extends State<OwedByGroupTab> {
  List<Map<String, dynamic>> owedMembers = [];
  Map<int, bool> selectedMap = {}; // id -> selected

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final groupProvider = Provider.of<GroupProvider>(context);
    final group = groupProvider.groups[widget.groupId];

    if (group != null) {

      print(group.incomeExpenses);
      owedMembers = group.incomeExpenses
          ?.where((e) => e.status == 'unpaid')
          .map((e) => {
        'id': e.id!,
        'name': e.member?.userName ?? 'Unknown',
        'amount': e.amount,
        'title': e.title,
        'description': e.description,
        'deadline': DateFormat('dd MMM yyyy')
            .format(e.createdAt!.add(const Duration(days: 3))),
      }).toList() ?? [];

      for (var m in owedMembers) {
        selectedMap.putIfAbsent(m['id'] as int, () => false);
      }
    }
  }

  void toggleAll(bool selected) {
    setState(() {
      for (var id in selectedMap.keys) {
        selectedMap[id] = selected;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (owedMembers.isEmpty) {
      return Center(child: Text("Your group hasn't created any expenses"));
    }
    print("expense changed + rebuild owed");

    final allSelected = selectedMap.values.every((v) => v);

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            children: [
              Checkbox(
                value: allSelected,
                onChanged: (value) => toggleAll(value ?? false),
                activeColor: Colors.orangeAccent,
              ),
              const Text(
                'Select All',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.separated(
              itemCount: owedMembers.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final m = owedMembers[index];
                final id = m['id'] as int;
                final selected = selectedMap[id] ?? false;

                return Material(
                  elevation: 1.5,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    decoration: BoxDecoration(
                      color: selected ? Colors.orange[50] : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: CheckboxListTile(
                      value: selected,
                      onChanged: (value) {
                        setState(() {
                          selectedMap[id] = value ?? false;
                        });
                      },
                      controlAffinity: ListTileControlAffinity.leading,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      title: Text(
                        m['title'],
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text("${m['name']} • Due: ${m['deadline']}",
                              style: const TextStyle(fontSize: 13)),
                          Text(
                            m['description'] ?? "",
                            style: const TextStyle(fontSize: 12, color: Colors.black54),
                          ),
                        ],
                      ),
                      secondary: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "\$${m['amount']}",
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: Colors.orangeAccent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () async {
                final expenseProvider =
                Provider.of<ExpenseProvider>(context, listen: false);
                await expenseProvider.repayFundToExpense(
                  widget.groupId,
                  selectedMap.entries
                      .where((e) => e.value)
                      .map<int>((e) => e.key)
                      .toList(),
                );
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(expenseProvider.message),
                  ),
                );
              },
              icon: const Icon(Icons.attach_money),
              label: const Text('Repay Selected Debts'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orangeAccent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                padding: const EdgeInsets.symmetric(vertical: 16),
                elevation: 2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// class OwedByGroupTab extends StatefulWidget {
//   const OwedByGroupTab({super.key});
//
//   @override
//   State<OwedByGroupTab> createState() => _OwedByGroupTabState();
// }
//
// class _OwedByGroupTabState extends State<OwedByGroupTab> {
//   final List<Map<String, dynamic>> owedMembers = [
//     {
//       'name': 'David',
//       'amount': 40.0,
//       'selected': false,
//       'title': 'Lunch Expense',
//       'description': 'Shared group lunch on 20 Apr',
//       'deadline': '30 Apr 2025',
//     },
//     {
//       'name': 'Ella',
//       'amount': 55.0,
//       'selected': false,
//       'title': 'Trip Contribution',
//       'description': 'Group trip to the beach',
//       'deadline': '5 May 2025',
//     },
//     {
//       'name': 'Frank',
//       'amount': 30.0,
//       'selected': false,
//       'title': 'Movie Night',
//       'description': 'Snacks & tickets',
//       'deadline': '28 Apr 2025',
//     },
//   ];
//
//   void toggleAll(bool selected) {
//     setState(() {
//       for (var member in owedMembers) {
//         member['selected'] = selected;
//       }
//     });
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final allSelected = owedMembers.every((e) => e['selected']);
//
//     return Padding(
//       padding: const EdgeInsets.all(12),
//       child: Column(
//         children: [
//           Row(
//             children: [
//               Checkbox(
//                 value: allSelected,
//                 onChanged: (value) => toggleAll(value ?? false),
//                 activeColor: Colors.orangeAccent,
//               ),
//               const Text(
//                 'Select All',
//                 style: TextStyle(fontWeight: FontWeight.w500),
//               ),
//             ],
//           ),
//           const SizedBox(height: 8),
//           Expanded(
//             child: ListView.separated(
//               itemCount: owedMembers.length,
//               separatorBuilder: (_, __) => const SizedBox(height: 10),
//               itemBuilder: (context, index) {
//                 final m = owedMembers[index];
//                 return Material(
//                   elevation: 1.5,
//                   borderRadius: BorderRadius.circular(14),
//                   child: Container(
//                     decoration: BoxDecoration(
//                       color: m['selected'] ? Colors.orange[50] : Colors.white,
//                       borderRadius: BorderRadius.circular(14),
//                     ),
//                     child: CheckboxListTile(
//                       value: m['selected'],
//                       onChanged: (value) {
//                         setState(() {
//                           m['selected'] = value ?? false;
//                         });
//                       },
//                       controlAffinity: ListTileControlAffinity.leading,
//                       shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(14),
//                       ),
//                       contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
//                       title: Text(
//                         m['title'],
//                         style: const TextStyle(fontWeight: FontWeight.w600),
//                       ),
//                       subtitle: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           const SizedBox(height: 4),
//                           Text("${m['name']} • Due: ${m['deadline']}",
//                               style: const TextStyle(fontSize: 13)),
//                           Text(
//                             m['description'],
//                             style: const TextStyle(fontSize: 12, color: Colors.black54),
//                           ),
//                         ],
//                       ),
//                       secondary: Column(
//                         mainAxisAlignment: MainAxisAlignment.center,
//                         children: [
//                           Text(
//                             "\$${m['amount']}",
//                             style: const TextStyle(
//                               fontWeight: FontWeight.bold,
//                               fontSize: 13,
//                               color: Colors.orangeAccent,
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ),
//                 );
//               },
//             ),
//           ),
//           const SizedBox(height: 12),
//           SizedBox(
//             width: double.infinity,
//             child: ElevatedButton.icon(
//               onPressed: () {
//                 // Handle repay logic
//               },
//               icon: const Icon(Icons.attach_money),
//               label: const Text('Repay Selected Debts'),
//               style: ElevatedButton.styleFrom(
//                 backgroundColor: Colors.orangeAccent,
//                 shape: RoundedRectangleBorder(
//                   borderRadius: BorderRadius.circular(16),
//                 ),
//                 padding: const EdgeInsets.symmetric(vertical: 16),
//                 elevation: 2,
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
