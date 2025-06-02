import 'dart:io';
import 'package:flutter/material.dart';

class ImagePickerBox extends StatelessWidget {
  final File? selectedImage;
  final String? oldImage;
  final VoidCallback onTap;

  const ImagePickerBox({
    Key? key,
    required this.selectedImage,
    this.oldImage,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    Widget content;

    if (selectedImage != null) {
      content = Image.file(selectedImage!, fit: BoxFit.cover, width: double.infinity, height: double.infinity);
    } else if (oldImage != null) {
      content = Image.network(oldImage!, fit: BoxFit.cover, width: double.infinity, height: double.infinity);
    } else {
      content = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.camera_alt_outlined, size: 40, color: Colors.orange),
          const SizedBox(height: 8),
          Text("Tap to upload image", style: TextStyle(color: Colors.grey.shade600)),
        ],
      );
    }

    return GestureDetector(
      onTap: onTap,
      child: DottedBorderContainer(child: content),
    );
  }
}

class DottedBorderContainer extends StatelessWidget {
  final Widget child;

  const DottedBorderContainer({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 160,
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border.all(
          color: Colors.orange.shade200,
          width: 2,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: child,
      ),
    );
  }
}
