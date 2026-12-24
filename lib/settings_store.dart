import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

const _fileName = 'setting.json';
const _listKeys = ['titles', 'descriptions', 'callsToAction'];

Future<Map<String, dynamic>> readSettings() async {
  final file = await openSettingsFile();
  return _decodeSettings(await file.readAsString());
}

Future<void> rememberExportDirectory(String directory) =>
    _rememberLocation('exportDirectory', directory);

Future<void> rememberImageDirectory(String? directory) =>
    _rememberLocation('imageDirectory', directory, removeLegacyImagePath: true);

Future<void> _rememberLocation(
  String key,
  String? value, {
  bool removeLegacyImagePath = false,
}) async {
  final file = await openSettingsFile();
  final settings = _decodeSettings(await file.readAsString());
  if (removeLegacyImagePath) settings.remove('lastImagePath');
  if (value == null) {
    settings.remove(key);
  } else {
    settings[key] = value;
  }
  await _replaceSettingsFile(
    file,
    const JsonEncoder.withIndent('  ').convert(settings),
  );
}

Map<String, dynamic> _decodeSettings(String text) {
  final decoded = jsonDecode(text);
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('Settings must be a JSON object.');
  }
  return decoded;
}

Future<File> openSettingsFile() async {
  final directory = await getApplicationSupportDirectory();
  final file = File.fromUri(directory.uri.resolve(_fileName));
  if (await file.exists()) return file;

  final defaults = await rootBundle.loadString(_fileName);
  try {
    await file.create(recursive: true, exclusive: true);
  } on PathExistsException {
    return file;
  }
  try {
    await file.writeAsString(defaults, flush: true);
  } catch (_) {
    await file.delete();
    rethrow;
  }
  return file;
}

Future<void> saveSettingsFile(File file, String text) async {
  final decoded = _decodeSettings(text);
  for (final key in [
    ..._listKeys,
    decoded.containsKey('hashtags') ? 'hashtags' : 'hashtagSets',
  ]) {
    final entries = decoded[key];
    if (entries is! List || entries.any((entry) => entry is! String)) {
      throw FormatException('"$key" must be an array of strings.');
    }
  }

  await _replaceSettingsFile(file, text);
}

Future<void> _replaceSettingsFile(File file, String text) async {
  final temp = await file.parent.createTemp('.settings-');
  try {
    final replacement = File.fromUri(temp.uri.resolve(_fileName));
    await replacement.writeAsString(text, flush: true);
    await replacement.rename(file.path);
  } finally {
    await temp.delete(recursive: true);
  }
}
