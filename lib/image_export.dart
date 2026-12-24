import 'dart:io';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';

import 'export_filename.dart';
import 'caption_settings.dart';
import 'dialogue/dialogue.dart';
import 'image_processing.dart';
import 'settings_store.dart';

const _androidExport = MethodChannel('contentor/export_directory');

Future<bool> exportPng(
  ui.Image image,
  double sigma, {
  required String originalName,
  List<Dialogue> dialogues = const [],
  CaptionSettings caption = const CaptionSettings(),
}) async {
  final fileName = buildExportFileName(originalName, DateTime.now());
  // Own a handle while encoding so closing the screen cannot dispose the
  // underlying image during an asynchronous render.
  final snapshot = image.clone();
  try {
    final bytes = await encodePng(
      snapshot,
      sigma,
      dialogues: dialogues,
      caption: caption,
    );
    if (Platform.isAndroid || Platform.isWindows) {
      return await _exportToDirectory(fileName, bytes);
    }
    final destination = await FilePicker.saveFile(
      fileName: fileName,
      bytes: bytes,
      mimeType: 'image/png',
      dialogTitle: 'Export PNG',
    );
    return destination != null;
  } finally {
    snapshot.dispose();
  }
}

Future<bool> _exportToDirectory(String name, Uint8List bytes) async {
  String? remembered;
  try {
    final value = (await readSettings())['exportDirectory'];
    if (value is String && value.trim().isNotEmpty) remembered = value;
  } on FormatException {
    // An invalid settings file cannot supply a destination.
  } on FileSystemException {
    // Let the picker supply a destination if settings are inaccessible.
  }
  if (remembered != null) {
    try {
      await _writeImage(remembered, name, bytes);
      return true;
    } on FileSystemException {
      // The directory may have moved or become inaccessible.
    } on PlatformException {
      // The Android document provider may have revoked access.
    }
  }

  final directory = Platform.isAndroid
      ? await _androidExport.invokeMethod<String>('pickDirectory')
      : await FilePicker.getDirectoryPath(dialogTitle: 'Choose export folder');
  if (directory == null) return false;
  await _writeImage(directory, name, bytes);
  await rememberExportDirectory(directory);
  return true;
}

Future<void> _writeImage(String directory, String name, Uint8List bytes) async {
  if (Platform.isAndroid) {
    await _androidExport.invokeMethod<void>('writeImage', {
      'directory': directory,
      'name': name,
      'bytes': bytes,
    });
    return;
  }
  final folder = Directory(directory);
  for (var index = 0; ; index++) {
    final fileName = index == 0
        ? name
        : '${name.substring(0, name.length - 4)}_$index.png';
    final file = File.fromUri(
      folder.uri.resolve(Uri.encodeComponent(fileName)),
    );
    try {
      await file.create(exclusive: true);
    } on PathExistsException {
      continue;
    }
    try {
      await file.writeAsBytes(bytes, flush: true);
    } catch (_) {
      await file.delete();
      rethrow;
    }
    return;
  }
}
