import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';

import 'settings_store.dart';

const imageExtensions = ['png', 'jpg', 'jpeg', 'webp'];

typedef PickedImage = ({Uint8List bytes, String name});

Future<PickedImage?> chooseImage() async {
  String? directory;
  try {
    final settings = await readSettings();
    final value = settings['imageDirectory'];
    if (value is String && value.trim().isNotEmpty) directory = value;
    if (settings.containsKey('lastImagePath')) {
      final oldPath = settings['lastImagePath'];
      if (directory == null &&
          !Platform.isAndroid &&
          oldPath is String &&
          oldPath.isNotEmpty) {
        directory = File(oldPath).parent.path;
      }
      await rememberImageDirectory(directory);
    }
  } on FormatException {
    // The picker can open at its default location.
  } on FileSystemException {
    // The picker can open even if settings are inaccessible.
  }

  if (Platform.isAndroid) {
    const channel = MethodChannel('contentor/export_directory');
    final file = await channel.invokeMapMethod<String, Object?>(
      'pickImage',
      Uri.tryParse(directory ?? '')?.scheme == 'content' ? directory : null,
    );
    if (file == null) return null;
    final name = file['name'] as String;
    final extension = name.contains('.')
        ? name.split('.').last.toLowerCase()
        : null;
    _checkExtension(extension);
    return _selectedImage(
      name,
      file['bytes'] as Uint8List,
      file['directory'] as String?,
    );
  }

  final folder = directory == null ? null : Directory(directory);
  final file = await FilePicker.pickFile(
    dialogTitle: 'Choose Image',
    type: FileType.custom,
    allowedExtensions: imageExtensions,
    initialDirectory: folder != null && await folder.exists()
        ? folder.path
        : null,
  );
  if (file == null) return null;

  _checkExtension(file.extension?.toLowerCase());
  final path = file.path;
  return _selectedImage(
    file.name,
    await file.readAsBytes(),
    path == null ? null : File(path).parent.path,
  );
}

void _checkExtension(String? extension) {
  if (!imageExtensions.contains(extension)) {
    throw const FormatException('Unsupported image format.');
  }
}

Future<PickedImage> _selectedImage(
  String name,
  Uint8List bytes,
  String? directory,
) async {
  if (bytes.isEmpty) throw const FormatException('The image is empty.');

  try {
    await rememberImageDirectory(directory);
  } on FormatException {
    // Keep the existing settings and open the image.
  } on FileSystemException {
    // An inaccessible settings file should not block opening the image.
  }
  return (bytes: bytes, name: name);
}
