import 'package:flutter/material.dart';
import 'package:group_expense_management/models/group_member_model.dart';
import 'package:group_expense_management/widgets/custom_datetime.dart';
import 'package:group_expense_management/widgets/image_picker_box_widget.dart';
import 'package:provider/provider.dart';
import 'dart:io';

import '../helpers/image_picker_helper.dart';
import '../models/fund_contribution_model.dart';
import '../models/funding_model.dart';
import '../models/user_model.dart';
import '../providers/funding_provider.dart';
import '../providers/group_provider.dart';

class PayFundScreen extends StatefulWidget {
  final int groupId;

  const PayFundScreen({
    Key? key,
    required this.groupId,
  }) : super(key: key);

  @override
  State<PayFundScreen> createState() => _PayFundScreenState();
}


class _PayFundScreenState extends State<PayFundScreen> {
  File? _selectedImage;

  final TextEditingController _titleController = TextEditingController(text: "Đóng quỹ");
  final TextEditingController _dateController = TextEditingController(text: DateTime.now().toString());
  Funding? _selectedFunding;
  List<GroupMember> _selectedMembers = [];


  Future<void> _pickImage() async {
    final image = await showImageSourcePicker(context: context);

    if (image != null) {
      setState(() {
        _selectedImage = image;
      });
    }
  }

  void _submit() async {
    final title = _titleController.text.trim();
    final dateText = _dateController.text.trim();

    final fundProvider = Provider.of<FundingProvider>(context, listen: false);
    if (title.isEmpty || dateText.isEmpty || _selectedImage == null || _selectedFunding == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Please fill all fields and select an image.")),
      );
      return;
    }

    try {
      final contributionDate = DateTime.parse(dateText);
      final fundContribution = FundContribution(
        title: title,
        contributionDate: contributionDate,
        amount: _selectedFunding!.amountPerMember??0,
        fundingId: _selectedFunding!.id!,
        groupId: _selectedFunding!.groupId,
      );


      await fundProvider.addContributions(
        widget.groupId,
        _selectedFunding!.id!,
        fundContribution,
        _selectedMembers,
        _selectedImage,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(fundProvider.message)),
      );

      Navigator.pop(context);
    } catch (e) {
      print("Submit error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(fundProvider.message)),
      );
    }
  }


  @override
  void dispose() {
    _titleController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final groupProvider = Provider.of<GroupProvider>(context);
    final fundings = groupProvider.groups[widget.groupId]?.fundings.where((f) => f.status == "ongoing").toList() ?? [];
    final unpaidMembers = _selectedFunding?.unpaid ?? [];

    return Scaffold(
      appBar: AppBar(
        title: Text("Confirm Contribution"),
        backgroundColor: const Color(0xFFFF7043),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          if(fundings.length == 0){
            return Center(child: Text("No fund need to contribute"),);
          }
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildFundDropdown(fundings),
                      SizedBox(height: 12),
                      _buildEditableTile("Title", _titleController),
                      SizedBox(height: 12),
                      CustomDateTimeField(label: "Contribution Date", controller: _dateController),
                      SizedBox(height: 16),
                      if (_selectedFunding != null)
                        _buildMemberSelection(unpaidMembers as List<GroupMember>),
                      SizedBox(height: 24),
                      Text("Upload Transaction Image", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      SizedBox(height: 12),
                      ImagePickerBox(selectedImage: _selectedImage, onTap: _pickImage),
                      Spacer(),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: (_selectedImage != null && _selectedFunding != null && _selectedMembers.isNotEmpty)
                              ? _submit
                              : null,
                          icon: Icon(Icons.check_circle_outline),
                          label: Text("Submit Confirmation"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orangeAccent,
                            padding: EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoTile(String label, String value) {
    return Row(
      children: [
        Text("$label: ",
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
        Expanded(
          child: Text(value,
              style: TextStyle(fontSize: 16, color: Colors.grey.shade800)),
        ),
      ],
    );
  }

  Widget _buildEditableTile(String label, TextEditingController controller, {String? hintText}) {
    return Row(
      children: [
        SizedBox(
          width: 130,
          child: Text("$label: ",
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
        ),
        Expanded(
          child: TextField(
            controller: controller,
            decoration: InputDecoration(
              hintText: hintText ?? '',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          ),
        ),
      ],
    );
  }
  Widget _buildFundDropdown(List<Funding> fundings) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Select Fund", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
        SizedBox(height: 8),
        DropdownButtonFormField<Funding>(
          value: _selectedFunding,
          items: fundings.map((funding) {
            return DropdownMenuItem(
              value: funding,
              child: Text(funding.title),
            );
          }).toList(),
          onChanged: (value) {
            setState(() {
              _selectedFunding = value;
              _selectedMembers.clear(); // reset nếu cần
            });
          },
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          ),
        ),
      ],
    );
  }
  Widget _buildMemberSelection(List<GroupMember> members) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Select Members", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
        ...members.map((member) {
          return CheckboxListTile(
            title: Text(member.userName ?? "Unknown"),
            value: _selectedMembers.contains(member),
            onChanged: (selected) {
              setState(() {
                if (selected == true) {
                  _selectedMembers.add(member);
                } else {
                  _selectedMembers.remove(member);
                }
              });
            },
          );
        }).toList(),
      ],
    );
  }

}



