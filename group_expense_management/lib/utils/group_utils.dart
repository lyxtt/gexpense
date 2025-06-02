import 'package:intl/intl.dart';

import '../models/group_model.dart';

class GroupUtils {
  static Map<String, dynamic> extractCurrentFundAndFunders(Group group) {
    final totalFundings = group.fundings
        ?.map((f) => f.actualFund ?? 0.0)
        .fold(0.0, (sum, value) => sum + value) ?? 0.0;

    // Tổng chi tiêu (có thể lọc theo status nếu cần)
    final totalExpenses = group.incomeExpenses
        ?.where((e) => e.type == 'expense' && e.status != 'unpaid')
        ?.map((e) => e.amount ?? 0.0)
        .fold(0.0, (sum, value) => sum + value) ?? 0.0;

    // Budget nếu có
    final initialBudget = group.budgetAmount ?? 0.0;

    // Tổng quỹ hiện tại = fundings + budget - expenses
    final currentFund = totalFundings + initialBudget - totalExpenses;

    final allContributions = group.fundings
        ?.expand((f) => f.contributions ?? [])
        .toList() ?? [];

    final funders = allContributions.map((c) {
      final userId = c.userId ?? 'Unknown';
      final amount = c.amount.toStringAsFixed(2);
      final time = DateFormat('yyyy-MM-dd').format(c.contributionDate);
      return {
        'userId': userId,
        'amount': amount,
        'time': time,
      };
    }).toList();

    return {
      'currentFund': currentFund,
      'funders': funders,
    };
  }
}

// class GroupUtils {
//   static Map<String, dynamic> extractCurrentFundAndFunders(
//       Group group, {
//         DateTime? from,
//         DateTime? to,
//       }) {
//     // 1. Tính tổng actualFund
//     final currentFund = group.fundings
//         ?.map((f) => f.actualFund ?? 0.0)
//         .fold(0.0, (sum, value) => sum + value) ?? 0.0;
//
//     // 2. Gộp toàn bộ contributions từ các fundings
//     final allContributions = group.fundings
//         ?.expand((f) => f.contributions ?? [])
//         .where((c) {
//       if (from != null && c.createdAt.isBefore(from)) return false;
//       if (to != null && c.createdAt.isAfter(to)) return false;
//       return true;
//     }).toList() ?? [];
//
//     // 3. Nhóm theo memberId
//     final Map<String, List<FundContribution>> grouped = {};
//     for (var c in allContributions) {
//       final memberId = c.userId;
//       if (grouped[memberId] == null) {
//         grouped[memberId] = [];
//       }
//       grouped[memberId]!.add(c);
//     }
//
//     // 4. Tạo danh sách funders hiển thị
//     final funders = grouped.entries.map((entry) {
//       final contributions = entry.value;
//       final totalAmount = contributions
//           .map((c) => c.amount)
//           .fold(0.0, (sum, val) => sum + val);
//       final latestDate = contributions
//           .map((c) => c.contributionDate)
//           .reduce((a, b) => a!.isAfter(b!) ? a : b);
//       final name = contributions.first.userId ?? 'Unknown';
//
//       return {
//         'name': name,
//         'amount': totalAmount.toStringAsFixed(2),
//         'time': DateFormat('yyyy-MM-dd').format(latestDate!),
//       };
//     }).toList();
//
//     // 5. Sắp xếp theo số tiền giảm dần
//     funders.sort((a, b) => double.parse(b['amount']!).compareTo(double.parse(a['amount']!)));
//
//     return {
//       'currentFund': currentFund,
//       'funders': funders,
//     };
//   }
// }