import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/group_member_model.dart';
import '../models/funding_model.dart';
import '../providers/group_provider.dart';
import '../providers/funding_provider.dart';
import '../screens/confirm_contribution_screen.dart';
import '../screens/edit_funding_screen.dart';

class ContributeScreen extends StatelessWidget {
  final int groupId;

  const ContributeScreen({super.key, required this.groupId});

  @override
  Widget build(BuildContext context) {
    return Consumer<GroupProvider>(
      builder: (ctx, groupProvider, _) {
        final group = groupProvider.groups[groupId];

        if (group == null) {
          return const Center(child: Text("Group not found"));
        }

        final fundings = group.fundings ?? [];

        if (fundings.isEmpty) {
          return const Center(child: Text("Your group hasn't created any fundings yet."));
        }

        return Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildCurrentFundSummary(group.budgetAmount ?? 0),
                const SizedBox(height: 16),
                ...fundings.map((funding) => _buildFundingCard(context, groupId, group.memberInGroup, funding)).toList(),
              ],
            ),
          ),
          bottomNavigationBar: Padding(
            padding: const EdgeInsets.all(16.0),
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => PayFundScreen(groupId: groupId)),
                  );
                },
                icon: const Icon(Icons.attach_money),
                label: const Text("Contribute Now"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orangeAccent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCurrentFundSummary(double amount) {
    return Row(
      children: [
        const Icon(Icons.account_balance_wallet, color: Colors.orangeAccent),
        const SizedBox(width: 12),
        Text("Current Fund", style: TextStyle(fontSize: 16, color: Colors.orangeAccent.shade700)),
        const Spacer(),
        Text(
          "\$${amount.toStringAsFixed(2)}",
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.orangeAccent,
          ),
        ),
      ],
    );
  }

  Widget _buildFundingCard(BuildContext context, int groupId, List<GroupMember> members, Funding funding) {
    final unpaid = funding.unpaid ?? [];
    final paid = members.where((m) => funding.contributions!.any((u) => u.userId == m.userId && u.groupId == m.groupId)).toList();

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 3,
      margin: const EdgeInsets.only(bottom: 20),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        childrenPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        title: Text(funding.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        subtitle: Text("Deadline: ${funding.deadline}"),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildPopupMenu(context, groupId, funding),
            const Icon(Icons.expand_more, color: Colors.grey),
          ],
        ),
        children: [
          _buildFundingDetails(funding),
          const Divider(),
          _buildMemberSection("Unpaid Members", unpaid, funding.amountPerMember, false),
          _buildMemberSection("Paid Members", paid, funding.amountPerMember, true),
        ],
      ),
    );
  }

  Widget _buildFundingDetails(Funding funding) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (funding.description?.isNotEmpty ?? false)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(funding.description!, style: TextStyle(color: Colors.grey[700])),
          ),
        _buildIconTextRow(Icons.attach_money, "Goal: \$${funding.totalGoal}"),
        const SizedBox(height: 4),
        _buildIconTextRow(Icons.check_circle_outline, "Collected: \$${funding.actualFund}"),
      ],
    );
  }

  Widget _buildIconTextRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.orangeAccent),
        const SizedBox(width: 8),
        Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _buildMemberSection(String title, List<GroupMember> members, double amount, bool isPaid) {
    if (members.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        ...members
            .map((member) => _buildMemberTile(member, amount, isPaid))
            .toList(),
      ],
    );
  }

  Widget _buildMemberTile(GroupMember member, double amount, bool isPaid) {
    print(member.status);
    return Column(
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(
            radius: 16,
            backgroundColor: isPaid ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
            child: Text(
              (member.userName?.isNotEmpty ?? false)
                  ? member.userName![0].toUpperCase()
                  : "?",
              style: TextStyle(
                color: isPaid ? Colors.green : Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          title: Text(member.user?.userName ?? "Unknown"),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "\$${amount.toStringAsFixed(2)}",
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isPaid ? Colors.green : Colors.red,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isPaid ? "Settled" : "Unsettled",
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        Divider(height: 1, thickness: 0.5, color: Colors.grey.shade300),
      ],
    );
  }

  Widget _buildPopupMenu(BuildContext context, int groupId, Funding funding) {
    return PopupMenuButton<String>(
      icon: Icon(Icons.more_vert, color: Colors.grey[600]),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      onSelected: (value) {
        if (value == 'edit') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => EditCallForFundScreen(group: Provider.of<GroupProvider>(context, listen: false).groups[groupId]!, funding: funding),
            ),
          );
        } else if (value == 'settle') {
          _showSettleDialog(context, groupId, funding);
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          value: 'edit',
          child: Row(
            children: const [
              Icon(Icons.edit, color: Colors.blueAccent),
              SizedBox(width: 8),
              Text("Edit"),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'settle',
          child: Row(
            children: const [
              Icon(Icons.check_circle, color: Colors.green),
              SizedBox(width: 8),
              Text("Settle"),
            ],
          ),
        ),
      ],
    );
  }

  void _showSettleDialog(BuildContext context, int groupId, Funding funding) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Settle Fund"),
        content: Text("Are you sure you want to mark '${funding.title}' as settled?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              Provider.of<FundingProvider>(context, listen: false).updateFunding(
                groupId,
                Funding(
                  id: funding.id,
                  groupId: groupId,
                  title: funding.title,
                  totalGoal: funding.totalGoal,
                  amountPerMember: funding.amountPerMember,
                  status: 'settled',
                ),
              );
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text("${funding.title} has been marked as settled.")),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text("Settle"),
          ),
        ],
      ),
    );
  }
}
