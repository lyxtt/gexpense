import 'package:flutter/material.dart';

class CustomDateTimeField extends StatelessWidget {
  final String label;
  final TextEditingController controller;

  const CustomDateTimeField({
    super.key,
    required this.label,
    required this.controller,
  });

  Future<void> _selectDate(BuildContext context) async {
    DateTime initialDate = DateTime.tryParse(controller.text) ?? DateTime.now();

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null) {
      controller.text =
      "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
    }
  }
  Future<void> _selectDateTime(BuildContext context) async {
    DateTime initialDate = DateTime.tryParse(controller.text) ?? DateTime.now();

    final DateTime? date = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );

    if (date != null) {
      final TimeOfDay? time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(initialDate),
      );

      if (time != null) {
        final dateTime = DateTime(date.year, date.month, date.day, time.hour, time.minute);
        controller.text = dateTime.toIso8601String();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.datetime,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        suffixIcon: IconButton(
          icon: const Icon(Icons.calendar_today),
          onPressed: () => _selectDateTime(context),
        ),
      ),
    );
  }
}
