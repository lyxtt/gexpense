import 'dart:io';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:group_expense_management/models/funding_model.dart';
import 'package:group_expense_management/services/secure_storage_service.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/expense_model.dart';
import '../models/fund_contribution_model.dart';
import '../models/group_model.dart';
import '../providers/group_provider.dart';
import 'expense_statictis_screen.dart';
import 'package:path_provider/path_provider.dart';

class UserStatsScreen extends StatefulWidget {
  const UserStatsScreen({super.key});

  @override
  State<UserStatsScreen> createState() => _UserStatsScreenState();
}

class _UserStatsScreenState extends State<UserStatsScreen> {
  int selectedYear = DateTime.now().year;
  int? selectedMonth;
  String? selectedCategory;
  String? userId;

  @override
  void initState() {
    super.initState();
    _loadUserId();
  }

  Future<void> _loadUserId() async {
    final id = await SecureStorageService.getKey("user_id");
    setState(() {
      userId = id;
    });
  }

  Future<List<Funding>> getUserFundingsByFilter(
      List<Group> allGroups,
      String userId,
      int selectedYear,
      int? selectedMonth,
      ) async {
    List<Funding> userFundings = [];

    for (var group in allGroups) {
      for (var funding in group.fundings) {
        if (funding.contributions == null) continue;

        // Kiểm tra xem funding này có contribution của user trong khoảng thời gian filter không
        bool hasUserContribution = funding.contributions!.any((c) {
          if (c.userId != userId) return false;

          final date = c.contributionDate;
          if (date!.year != selectedYear) return false;
          if (selectedMonth != null && date.month != selectedMonth) return false;

          return true;
        });

        if (hasUserContribution) {
          userFundings.add(funding);
        }
      }
    }

    return userFundings;
  }
  double calculateTotalAmount(List<Funding> fundings, String userId, int? selectedYear, int? selectedMonth) {
    double total = 0;

    for (var funding in fundings) {
      for (var c in funding.contributions ?? []) {
        if (c.userId == userId) {
          final date = c.contributionDate;
          if (selectedYear != null && date.year != selectedYear) continue;
          if (selectedMonth != null && date.month != selectedMonth) continue;

          total += c.amount;
        }
      }
    }

    return total;
  }
  Map<String, double> calculateAmountByGroup(List<Funding> fundings) {
    final Map<String, double> data = {};

    for (var funding in fundings) {
      final groupName = funding.groupId.toString();
      data[groupName] = (data[groupName] ?? 0) + (funding.amountPerMember);
    }

    return data;
  }

  Future<void> exportStats(List<Funding> funding) async {
    final directory = await getTemporaryDirectory();
    final path = '${directory.path}/user_expenses_${DateTime.now().millisecondsSinceEpoch}.csv';
    final file = File(path);

    final csv = StringBuffer();
    csv.writeln("Title,Category,Amount,Date");
    for (final e in funding) {
      csv.writeln('"${e.title}","${e.groupId}","${e.amountPerMember}","${e.contributions}"');
    }
    await file.writeAsString(csv.toString());
    Share.shareXFiles([XFile(file.path)], text: 'Exported Your Expenses');
  }

  @override
  Widget build(BuildContext context) {
    final groups = Provider.of<GroupProvider>(context).groupsList; // List<Group>
    final currencyFormat = NumberFormat.decimalPattern('vi');
    if (userId == null) {
      // Đang load userId
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text("Thống kê cá nhân"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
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
                ],
              ),
              FutureBuilder<List<Funding>>(
                future: getUserFundingsByFilter(groups, userId!, selectedYear, selectedMonth),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(child: Text('Lỗi: ${snapshot.error}'));
                  }

                  final userFundings = snapshot.data ?? [];

                  final totalAmount = calculateTotalAmount(
                    userFundings,
                    userId!,
                    selectedYear,
                    selectedMonth,
                  );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ElevatedButton.icon(
                        onPressed: () => exportStats(userFundings),
                        icon: const Icon(Icons.file_download),
                        label: const Text("Export CSV"),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        "Tổng tiền bạn đã đóng: ₫${currencyFormat.format(totalAmount)}",
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      if (userFundings.isNotEmpty) ...[
                        UserCharts(expenses: userFundings, userId: userId!,),
                        const SizedBox(height: 12),
                        UserLists(expenses: userFundings),
                      ] else
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 40),
                            child: Text(
                              "Bạn chưa đóng góp nào trong khoảng thời gian này.",
                              style: TextStyle(fontSize: 16, color: Colors.grey),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              )
            ],
          ),
        ),
      ),
    );
  }


}
class UserCharts extends StatelessWidget {
  final List<Funding> expenses;
  final String userId;

  const UserCharts({
    super.key,
    required this.expenses,
    required this.userId,
  });

  @override
  Widget build(BuildContext context) {
    final byMonth = <String, double>{};

    for (var e in expenses) {
      for (var c in e.contributions ?? []) {
        if (c.userId == userId) {
          final month = DateFormat('MMM').format(c.contributionDate);
          byMonth[month] = (byMonth[month] ?? 0) + c.amount;
        }
      }
    }

    return Column(
      children: [
        SizedBox(height: 250, child: GroupPieChart(expenses: expenses, userId: userId)),
        const SizedBox(height: 12),
        SizedBox(height: 250, child: MonthlyBarChart(data: byMonth)),
      ],
    );
  }
}

class UserLists extends StatelessWidget {
  final List<Funding> expenses;
  const UserLists({super.key, required this.expenses});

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
              "${DateFormat('dd MMM yyyy').format(DateTime.now())} • ${e.title} • ${e.groupId}"),
          trailing: Text("₫${currencyFormat.format(e.amountPerMember)}",
              style: const TextStyle(color: Colors.orangeAccent)),
        );
      },
    );
  }
}
class GroupPieChart extends StatelessWidget {
  final List<Funding> expenses;
  final String userId;

  const GroupPieChart({
    super.key,
    required this.expenses,
    required this.userId,
  });

  @override
  Widget build(BuildContext context) {
    final groups = Provider.of<GroupProvider>(context, listen: false).groups;
    final data = <String, double>{};

    for (var funding in expenses) {
      for (var c in funding.contributions ?? []) {
        if (c.userId == userId) {
          final key = "Nhóm ${groups[funding.groupId]!.name}";
          data[key] = (data[key] ?? 0) + c.amount;
        }
      }
    }

    if (data.isEmpty) {
      return const Center(child: Text("Không có dữ liệu để hiển thị biểu đồ nhóm."));
    }

    final total = data.values.fold(0.0, (sum, val) => sum + val);
    final keys = data.keys.toList();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          flex: 1,
          child: SizedBox(
            height: 30,
            child: PieChart(
              PieChartData(
                sections: data.entries.map((e) {
                  final percent = (e.value / total) * 100;
                  final index = keys.indexOf(e.key);
                  return PieChartSectionData(
                    value: e.value,
                    title: "${percent.toStringAsFixed(1)}%",
                    color: Colors.primaries[index % Colors.primaries.length],
                    radius: 85,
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
        Expanded(
          flex: 1,
          child: Column(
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
                    Expanded(
                      child: Text(e.key, overflow: TextOverflow.ellipsis),
                    )
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}
