import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../editor_spacing.dart';
import '../post_metadata.dart';
import '../settings_store.dart';

class PostMetadataSection extends StatefulWidget {
  const PostMetadataSection({super.key});

  @override
  State<PostMetadataSection> createState() => PostMetadataSectionState();
}

class PostMetadataSectionState extends State<PostMetadataSection> {
  static final _fieldActionStyle = IconButton.styleFrom(
    minimumSize: const Size.square(36),
    padding: const EdgeInsets.all(6),
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  );
  final _title = TextEditingController();
  final _caption = TextEditingController();
  final _random = Random();
  Map<CaptionPart, String> _captionParts = {};
  bool _loading = false;
  bool _titleEdited = false;
  bool _captionEdited = false;

  Future<void> randomizeAll() => _generate(title: true, caption: true);

  @override
  void initState() {
    super.initState();
    _generate(title: true, caption: true, initial: true);
  }

  Future<void> _generate({
    bool title = false,
    bool caption = false,
    CaptionPart? part,
    bool initial = false,
  }) async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      final settings = await readSettings();
      if (!mounted) return;
      final generator = PostMetadataGenerator(settings, _random);
      if (title && (!initial || !_titleEdited)) {
        _title.text = generator.generateTitle();
      }
      if (caption && (!initial || !_captionEdited)) {
        _captionParts = {
          for (final part in CaptionPart.values)
            part: generator.generatePart(part),
        };
        _caption.text = _joinParts(_captionParts);
      } else if (part != null) {
        _captionParts = _editedParts()..[part] = generator.generatePart(part);
        _caption.text = _joinParts(_captionParts);
      }
    } catch (_) {
      if (mounted) _feedback('Could not read post metadata settings.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _joinParts(Map<CaptionPart, String> parts) => CaptionPart.values
      .map((part) => parts[part] ?? '')
      .where((text) => text.trim().isNotEmpty)
      .join('\n\n');

  Map<CaptionPart, String> _editedParts() {
    if (_caption.text == _joinParts(_captionParts)) return _captionParts;
    final blocks = _caption.text
        .split(RegExp(r'\r?\n[ \t]*\r?\n'))
        .where((block) => block.trim().isNotEmpty)
        .toList();
    if (blocks.isEmpty) return {};
    final parts = <CaptionPart, String>{};
    if (blocks.last.trim().startsWith('#') ||
        (blocks.length >= 3 &&
            _captionParts[CaptionPart.hashtags]?.isNotEmpty == true)) {
      parts[CaptionPart.hashtags] = blocks.removeLast();
    }
    if (blocks.length == 1 &&
        _captionParts[CaptionPart.description]?.isNotEmpty != true &&
        _captionParts[CaptionPart.callToAction]?.isNotEmpty == true) {
      parts[CaptionPart.callToAction] = blocks.single;
    } else if (blocks.isNotEmpty) {
      parts[CaptionPart.description] = blocks.removeAt(0);
      if (blocks.isNotEmpty) {
        parts[CaptionPart.callToAction] = blocks.join('\n\n');
      }
    }
    return parts;
  }

  Future<void> _copy(String value, String label) async {
    try {
      await Clipboard.setData(ClipboardData(text: value));
      if (mounted) _feedback('$label copied.');
    } catch (_) {
      if (mounted) _feedback('Could not copy $label.');
    }
  }

  void _feedback(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
      );
  }

  @override
  void dispose() {
    _title.dispose();
    _caption.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: editorSpacing,
      children: [
        _field(
          label: 'Title',
          controller: _title,
          onChanged: (_) => _titleEdited = true,
          onRefresh: () => _generate(title: true),
        ),
        _field(
          label: 'Caption',
          controller: _caption,
          multiline: true,
          onChanged: (_) => _captionEdited = true,
          onRefresh: () => _generate(caption: true),
        ),
      ],
    );
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    required ValueChanged<String> onChanged,
    required VoidCallback onRefresh,
    bool multiline = false,
  }) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: TextField(
          controller: controller,
          onChanged: onChanged,
          minLines: 1,
          maxLines: multiline ? null : 1,
          keyboardType: multiline
              ? TextInputType.multiline
              : TextInputType.text,
          decoration: InputDecoration(
            labelText: label,
            alignLabelWithHint: multiline,
            border: const OutlineInputBorder(),
          ),
        ),
      ),
      if (multiline)
        Column(
          children: [
            _shuffle('Shuffle full caption', onRefresh),
            _shuffle(
              'Shuffle description',
              () => _generate(part: CaptionPart.description),
            ),
            _shuffle(
              'Shuffle call to action',
              () => _generate(part: CaptionPart.callToAction),
            ),
            _shuffle(
              'Shuffle hashtags',
              () => _generate(part: CaptionPart.hashtags),
            ),
          ],
        )
      else
        _shuffle('Shuffle $label', onRefresh),
      IconButton(
        tooltip: 'Copy $label',
        style: _fieldActionStyle,
        iconSize: 18,
        onPressed: () => _copy(controller.text, label),
        icon: const Icon(Icons.copy_outlined),
      ),
    ],
  );

  Widget _shuffle(String tooltip, VoidCallback onPressed) => IconButton(
    tooltip: tooltip,
    style: _fieldActionStyle,
    iconSize: 18,
    onPressed: _loading ? null : onPressed,
    icon: const Icon(Icons.shuffle),
  );
}
