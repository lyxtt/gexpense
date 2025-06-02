import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_iconpicker/flutter_iconpicker.dart' as FlutterIconPicker;

import '../models/category_model.dart';
import '../providers/expense_provider.dart';
import '../widgets/custom_text_field.dart';

class AddCategoryScreen extends StatefulWidget {
  final int groupId;
  const AddCategoryScreen({super.key, required this.groupId});

  @override
  State<AddCategoryScreen> createState() => _AddCategoryScreenState();
}

class _AddCategoryScreenState extends State<AddCategoryScreen> {
  final _nameController = TextEditingController();
  IconData? _selectedIcon;
  Future<void> _pickIcon() async {
    IconData? icon = await FlutterIconPicker.showIconPicker(
      context,
      iconPackModes: [FlutterIconPicker.IconPack.material],
      title: const Text('Select an Icon'),
      closeChild: const Text('Close'),
      iconPickerShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      backgroundColor: Theme.of(context).dialogBackgroundColor,
    );

    if (icon != null) {
      setState(() {
        _selectedIcon = icon;
      });
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: const Text('Add New Category'),
          backgroundColor: const Color(0xFFFF7043),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            CustomTextField(
              label: "Category Name",
              controller: _nameController,
            ),
            const SizedBox(height: 24),

            // Icon display & pick
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _selectedIcon ?? Icons.category,
                    size: 40,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _pickIcon,
                    icon: const Icon(Icons.edit),
                    label: const Text("Choose Icon"),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: () async {
                final name = _nameController.text.trim();

                if (name.isNotEmpty && _selectedIcon != null) {
                  final category = Category(
                    groupId: widget.groupId,
                    name: name,
                    icon: _selectedIcon!.codePoint.toString(),
                  );

                  final rootContext = Navigator.of(context).context;
                  try {
                    await Provider.of<ExpenseProvider>(context, listen: false)
                        .createCategory(widget.groupId, category);
                    ScaffoldMessenger.of(rootContext).showSnackBar(
                      const SnackBar(content: Text('Category added successfully')),
                    );
                    Navigator.pop(rootContext);
                  } catch (e) {
                    ScaffoldMessenger.of(rootContext).showSnackBar(
                      SnackBar(content: Text('Error: $e')),
                    );
                  }
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please enter a name and choose an icon')),
                  );
                }
              },
              child: const Text('Add Category'),
            ),
          ],
        ),
      ),
    );
  }
}
