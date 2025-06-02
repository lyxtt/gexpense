import 'dart:io';
import 'package:flutter/material.dart';
import 'package:group_expense_management/models/group_model.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../models/group_member_model.dart';
import '../models/user_model.dart';
import '../providers/group_provider.dart';
import '../widgets/custom_text_field.dart';

class AddGroupScreen extends StatefulWidget {
  const AddGroupScreen({super.key});

  @override
  State<AddGroupScreen> createState() => _AddGroupScreenState();
}

class _AddGroupScreenState extends State<AddGroupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _budgetController = TextEditingController();
  final _thresholdController = TextEditingController();
  final List<GroupMember> _selectedMembers = [];


  File? _avatarFile;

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
      await groupProvider.createGroup(
          name: _nameController.text,
          budget: double.tryParse(_budgetController.text) ?? 0,
          threshold: double.tryParse(_thresholdController.text) ?? 0,
          avatarFile: _avatarFile,
          members: _selectedMembers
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
  void initState() {
    super.initState();
    // Fetch all users when the screen is initialized
    final groupProvider = Provider.of<GroupProvider>(context, listen: false);
    groupProvider.fetchAllUsers();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: const Text("Create Group"),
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
                child: CircleAvatar(
                  radius: 48,
                  backgroundImage: _avatarFile != null ? FileImage(_avatarFile!) : null,
                  child: _avatarFile == null
                      ? const Icon(Icons.add_a_photo, size: 32)
                      : null,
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
              /// Member Autocomplete
              Consumer<GroupProvider>(
                builder: (context, groupProvider, child) {
                  if (groupProvider.allUsers.isEmpty) {
                    return const CircularProgressIndicator();
                  }

                  return Autocomplete<UserModel>(
                    displayStringForOption: (user) => user.email,
                    optionsBuilder: (TextEditingValue textEditingValue) {
                      if (textEditingValue.text.isEmpty) {
                        return const Iterable<UserModel>.empty();
                      }
                      return groupProvider.allUsers.where((user) =>
                      user.email.toLowerCase().contains(textEditingValue.text.toLowerCase()) ||
                          user.userName.toLowerCase().contains(textEditingValue.text.toLowerCase()));
                    },
                    onSelected: (UserModel selectedUser) {
                      if (!_selectedMembers.any((m) => m.userId == selectedUser.id)) {
                        setState(() {
                          _selectedMembers.add(GroupMember(
                            id: 0,
                            userId: selectedUser.id,
                            user: selectedUser
                          ));
                        });
                      }
                    },
                    fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                      return TextField(
                        controller: controller,
                        focusNode: focusNode,
                        decoration: const InputDecoration(
                          labelText: 'Add member (email or username)',
                        ),
                        onSubmitted: (_) => onFieldSubmitted(),
                      );
                    },
                    optionsViewBuilder: (context, onSelected, options) {
                      return Material(
                        elevation: 4,
                        child: SizedBox(
                          height: 10,
                          child: ListView.builder(
                            itemCount: options.length,
                            itemBuilder: (context, index) {
                              final user = options.elementAt(index);
                              return ListTile(
                                title: Text("${user.email} - ${user.userName}"),
                                onTap: () => onSelected(user),
                              );
                            },
                          ),
                        ),
                      );
                    },
                  );
                },
              ),

              const SizedBox(height: 20),

              /// Selected Members List
              if (_selectedMembers.isNotEmpty)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Selected Members:", style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: _selectedMembers.map((member) {
                          return Chip(
                            label: Text(member.user!.userName),
                            onDeleted: () {
                              setState(() {
                                _selectedMembers.removeWhere((m) => m.userId == member.userId);
                              });
                            },
                            deleteIcon: const Icon(Icons.close),
                            backgroundColor: Colors.blue.shade100,
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 24),
              ElevatedButton.icon(
                icon: const Icon(Icons.group_add),
                label: const Text("Create"),
                onPressed: _submitForm,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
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
