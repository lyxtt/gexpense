import 'dart:io';

import 'package:flutter/material.dart';
import 'package:group_expense_management/widgets/avatar_widget.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models/group_model.dart';
import '../models/user_model.dart';
import '../providers/group_provider.dart';
import '../widgets/custom_text_field.dart';

class EditGroupScreen extends StatefulWidget {
  final Group group;

  const EditGroupScreen({super.key, required this.group});

  @override
  State<EditGroupScreen> createState() => _EditGroupScreenState();
}

class _EditGroupScreenState extends State<EditGroupScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _budgetController;
  late TextEditingController _thresholdController;

  File? _avatarFile;

  @override
  void initState() {
    super.initState();
    final group = widget.group;

    _nameController = TextEditingController(text: group.name);
    _budgetController = TextEditingController(text: group.budgetAmount?.toString() ?? '');
    _thresholdController = TextEditingController(text: group.alertThreshold?.toString() ?? '');
  }

  Future<void> _pickImage() async {
    final pickedFile = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _avatarFile = File(pickedFile.path);
      });
    }
  }

  void _submitForm() async {
    if (_formKey.currentState!.validate()) {
      final groupProvider = Provider.of<GroupProvider>(context, listen: false);
      Group updatedGroup = Group(
        id: widget.group.id,
        name: _nameController.text,
        budgetAmount: double.tryParse(_budgetController.text) ?? 0,
        alertThreshold: double.tryParse(_thresholdController.text) ?? 0,
        status: widget.group.status,
        avatar: widget.group.avatar
      );
      await groupProvider.updateGroup(
        updatedGroup,
        _avatarFile
      );

      if (mounted) {
        final message = groupProvider.message;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message.isNotEmpty ? message : "Error")),
        );
        if (message.contains('successfully')) {
          Navigator.pop(context);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Update Group"),
        backgroundColor: const Color(0xFFFF7043),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              GestureDetector(
                onTap: _pickImage,
                child: AvatarWidget(
                  radius: 48,
                  imageProvider: _avatarFile != null
                      ? FileImage(_avatarFile!)
                      : (widget.group.avatar != null
                      ? NetworkImage(widget.group.avatar!)
                      : null) as ImageProvider?,
                  fallbackChild: const Icon(Icons.add_a_photo, size: 32),
                ),
              ),
              const SizedBox(height: 16),
              CustomTextField(label: "Name", controller: _nameController),
              CustomTextField(
                label: "Budget",
                controller: _budgetController,
                keyboardType: TextInputType.number,
                isRequired: false,
              ),
              CustomTextField(
                label: "Alert Threshold (%)",
                controller: _thresholdController,
                keyboardType: TextInputType.number,
                isRequired: false,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                icon: const Icon(Icons.save),
                label: const Text("Update"),
                onPressed: _submitForm,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
