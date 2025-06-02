import 'package:flutter/material.dart';
import 'package:group_expense_management/models/expense_model.dart';
import 'package:group_expense_management/providers/group_provider.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:io';
import 'dart:convert';
import 'package:path_provider/path_provider.dart';

class ExpenseStatsScreen extends StatefulWidget {
  final int groupId;
  const ExpenseStatsScreen({super.key, required this.groupId});

  @override
  State<ExpenseStatsScreen> createState() => _ExpenseStatsScreenState();
}

class _ExpenseStatsScreenState extends State<ExpenseStatsScreen> {
  int selectedYear = DateTime.now().year;
  int? selectedMonth;
  String? selectedCategory;

  List<IncomeExpense> getFilteredExpenses(List<IncomeExpense> all) {
    return all.where((e) {
      final date = e.spentAt;
      if (date == null) return false;

      final matchYear = date.year == selectedYear;
      final matchMonth = selectedMonth == null || date.month == selectedMonth;
      final matchCategory =
          selectedCategory == null || e.category?.name == selectedCategory;

      return matchYear && matchMonth && matchCategory;
    }).toList();
  }

  Future<void> exportStats(List<IncomeExpense> expenses) async {
    final directory = await getTemporaryDirectory();
    final path = '${directory.path}/expenses_${DateTime.now().millisecondsSinceEpoch}.csv';
    final file = File(path);

    final csv = StringBuffer();
    csv.writeln("Title,Category,User,Amount,Date");
    for (final e in expenses) {
      csv.writeln(
          '"${e.title}","${e.category?.name}","${e.member?.userName}","${e.amount}","${e.spentAt}"');
    }
    await file.writeAsString(csv.toString());
    Share.shareXFiles([XFile(file.path)], text: 'Exported Expenses');
  }

  @override
  Widget build(BuildContext context) {
    final group = Provider.of<GroupProvider>(context).groups[widget.groupId];
    if (group == null) return const Center(child: CircularProgressIndicator());

    final expenses = group.incomeExpenses.where((e) => e.amount > 0).toList();
    final filteredExpenses = getFilteredExpenses(expenses);

    final categories = {
      for (var e in expenses)
        if (e.category?.name != null) e.category!.name!: true
    }.keys.toList();
    categories.sort();

    final totalAmount = filteredExpenses.fold(0.0, (sum, e) => sum + e.amount);
    final currencyFormat = NumberFormat.decimalPattern('vi');

    return Padding(
      padding: const EdgeInsets.all(12),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                DropdownButton<int>(
                  value: selectedYear,
                  items: List.generate(5, (i) => DateTime.now().year - i)
                      .map((y) => DropdownMenuItem(
                    value: y,
                    child: Text(y.toString()),
                  ))
                      .toList(),
                  onChanged: (v) => setState(() => selectedYear = v!),
                ),
                DropdownButton<int?>(
                  hint: const Text("Tháng"),
                  value: selectedMonth,
                  items: [
                    const DropdownMenuItem(value: null, child: Text("Tất cả tháng")),
                    ...List.generate(12, (i) => i + 1).map((m) => DropdownMenuItem(
                      value: m,
                      child: Text("Tháng $m"),
                    ))
                  ],
                  onChanged: (v) => setState(() => selectedMonth = v),
                ),
                DropdownButton<String?>(
                  hint: const Text("Hạng mục"),
                  value: selectedCategory,
                  items: [
                    const DropdownMenuItem(value: null, child: Text("Tất cả")),
                    ...categories.map((c) => DropdownMenuItem(
                      value: c,
                      child: Text(c),
                    ))
                  ],
                  onChanged: (v) => setState(() => selectedCategory = v),
                ),
                ElevatedButton.icon(
                  onPressed: () => exportStats(filteredExpenses),
                  icon: const Icon(Icons.file_download),
                  label: const Text("Export CSV"),
                )
              ],
            ),
            const SizedBox(height: 20),
            Text(
              "Tổng chi tiêu: ₫${currencyFormat.format(totalAmount)}",
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            if (totalAmount > 0) ...[
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 500),
                child: ExpenseCharts(key: ValueKey(filteredExpenses.hashCode), expenses: filteredExpenses),
              ),
              const SizedBox(height: 12),
              ExpenseList(expenses: filteredExpenses),
            ] else
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Text(
                    "Không có chi tiêu nào trong khoảng thời gian này.",
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                ),
              )
          ],
        ),
      ),
    );
  }
}

class ExpenseCharts extends StatelessWidget {
  final List<IncomeExpense> expenses;
  const ExpenseCharts({super.key, required this.expenses});

  @override
  Widget build(BuildContext context) {
    final byCategory = <String, double>{};
    final byMonth = <String, double>{};

    for (var e in expenses) {
      final cat = e.category?.name ?? "Khác";
      byCategory[cat] = (byCategory[cat] ?? 0) + e.amount;

      final month = DateFormat('MMM').format(e.spentAt!);
      byMonth[month] = (byMonth[month] ?? 0) + e.amount;
    }

    return Column(
      children: [
        SizedBox(height: 250, child: CategoryPieChart(data: byCategory)),
        const SizedBox(height: 12),
        SizedBox(height: 250, child: MonthlyBarChart(data: byMonth)),
      ],
    );
  }
}

class CategoryPieChart extends StatelessWidget {
  final Map<String, double> data;
  const CategoryPieChart({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final total = data.values.fold(0.0, (sum, val) => sum + val);
    final keys = data.keys.toList();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center, // Align vertically center
      children: [
        // Pie chart on the left
        Expanded(
          flex: 2,
          child: SizedBox(
            height: 500,
            child: PieChart(
              PieChartData(
                sections: data.entries.map((e) {
                  final percent = (e.value / total) * 100;
                  final index = keys.indexOf(e.key);
                  return PieChartSectionData(
                    value: e.value,
                    title: "${percent.toStringAsFixed(1)}%",
                    color: Colors.primaries[index % Colors.primaries.length],
                    radius: 95,
                    titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                  );
                }).toList(),
                sectionsSpace: 2,
                centerSpaceRadius: 0,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        // Legend on the right
        Expanded(
          flex: 1,
          child: SizedBox(
            height: 200,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: data.entries.map((e) {
                final index = keys.indexOf(e.key);
                final color = Colors.primaries[index % Colors.primaries.length];
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          e.key,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }
}


class MonthlyBarChart extends StatelessWidget {
  final Map<String, double> data;
  const MonthlyBarChart({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    return BarChart(
      BarChartData(
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= data.length) return const SizedBox();
                return Text(data.keys.elementAt(index));
              },
            ),
          ),
        ),
        barGroups: data.entries.toList().asMap().entries.map((entry) {
          final i = entry.key;
          final e = entry.value;
          return BarChartGroupData(x: i, barRods: [BarChartRodData(toY: e.value)]);
        }).toList(),
      ),
    );
  }
}

class ExpenseList extends StatelessWidget {
  final List<IncomeExpense> expenses;
  const ExpenseList({super.key, required this.expenses});

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.decimalPattern('vi');

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: expenses.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final e = expenses[index];
        return ListTile(
          leading: const Icon(Icons.receipt_long),
          title: Text(e.title),
          subtitle: Text(
              "${DateFormat('dd MMM yyyy').format(e.spentAt!)} • ${e.category?.name} • ${e.member?.userName}"),
          trailing: Text("₫${currencyFormat.format(e.amount)}",
              style: const TextStyle(color: Colors.orangeAccent)),
        );
      },
    );
  }
}
