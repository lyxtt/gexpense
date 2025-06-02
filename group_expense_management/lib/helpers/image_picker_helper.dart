import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

Future<File?> showImageSourcePicker({required BuildContext context}) async {
  final picker = ImagePicker();

  final pickedFile = await showModalBottomSheet<XFile?>(
    context: context,
    builder: (context) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: Icon(Icons.camera_alt),
            title: Text('Chụp ảnh bằng Camera'),
            onTap: () async {
              final picked = await picker.pickImage(source: ImageSource.camera);
              Navigator.pop(context, picked);
            },
          ),
          ListTile(
            leading: Icon(Icons.photo),
            title: Text('Chọn từ Thư viện'),
            onTap: () async {
              final picked = await picker.pickImage(source: ImageSource.gallery);
              Navigator.pop(context, picked);
            },
          ),
        ],
      );
    },
  );

  return pickedFile != null ? File(pickedFile.path) : null;
}
