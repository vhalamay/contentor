import 'dart:io';

import 'package:flutter/material.dart';

import 'editor_spacing.dart';
import 'settings_store.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _text = TextEditingController();
  File? _file;
  String? _error;
  bool _busy = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final file = await openSettingsFile();
      final text = await file.readAsString();
      if (!mounted) return;
      _text.text = text;
      setState(() => _file = file);
    } catch (error) {
      if (mounted) setState(() => _error = 'Could not open settings. $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save(File file) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await saveSettingsFile(file, _text.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Settings saved.')));
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (error) {
      if (mounted) setState(() => _error = 'Could not save settings. $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final file = _file;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        actions: [
          IconButton(
            tooltip: 'Save settings',
            onPressed: _busy || file == null ? null : () => _save(file),
            icon: const Icon(Icons.save_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(editorPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: editorSpacing,
            children: [
              if (_busy) const LinearProgressIndicator(),
              if (_error case final error?)
                Text(
                  error,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              if (file != null)
                Expanded(
                  child: TextField(
                    controller: _text,
                    readOnly: _busy,
                    expands: true,
                    maxLines: null,
                    autocorrect: false,
                    enableSuggestions: false,
                    smartQuotesType: SmartQuotesType.disabled,
                    smartDashesType: SmartDashesType.disabled,
                    style: const TextStyle(fontFamily: 'monospace'),
                    textAlignVertical: TextAlignVertical.top,
                    decoration: const InputDecoration(
                      labelText: 'setting.json',
                      alignLabelWithHint: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
