import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../editor_spacing.dart';

import '../caption_settings.dart';

final _extraSpaces = RegExp(r' +(?=[\r\n])|(?<=[\r\n]) +| {2,}');

final _spaceFormatter = TextInputFormatter.withFunction((_, value) {
  if (!value.composing.isCollapsed) return value;
  final matches = _extraSpaces.allMatches(value.text).toList();
  if (matches.isEmpty) return value;

  final text = StringBuffer();
  var end = 0;
  var base = value.selection.baseOffset;
  var extent = value.selection.extentOffset;
  for (final match in matches) {
    final nextToLineBreak =
        (match.start > 0 && '\r\n'.contains(value.text[match.start - 1])) ||
        (match.end < value.text.length &&
            '\r\n'.contains(value.text[match.end]));
    final kept = nextToLineBreak ? 0 : 1;
    text.write(value.text.substring(end, match.start + kept));
    final removedFrom = match.start + kept;
    final removed = match.end - removedFrom;
    base -= (value.selection.baseOffset - removedFrom).clamp(0, removed);
    extent -= (value.selection.extentOffset - removedFrom).clamp(0, removed);
    end = match.end;
  }
  text.write(value.text.substring(end));

  return value.copyWith(
    text: text.toString(),
    selection: value.selection.copyWith(baseOffset: base, extentOffset: extent),
    composing: TextRange.empty,
  );
});

class TextFormatEditor extends StatefulWidget {
  const TextFormatEditor({
    super.key,
    required this.label,
    required this.value,
    required this.fontSizes,
    required this.enabled,
    required this.onSave,
    required this.onPreview,
    required this.onClose,
  });

  final CaptionSettings value;
  final String label;
  final List<double> fontSizes;
  final bool enabled;
  final ValueChanged<CaptionSettings> onSave;
  final ValueChanged<CaptionSettings> onPreview;
  final VoidCallback onClose;

  @override
  State<TextFormatEditor> createState() => _TextFormatEditorState();
}

class _TextFormatEditorState extends State<TextFormatEditor> {
  late final _text = TextEditingController(text: widget.value.text);
  late CaptionSettings _draft = widget.value;

  void _preview(CaptionSettings value) {
    setState(() => _draft = value.copyWith(text: _text.text));
    widget.onPreview(_draft);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.enabled;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: editorSpacing,
      children: [
        TextFormField(
          controller: _text,
          enabled: enabled,
          minLines: 1,
          maxLines: 4,
          inputFormatters: [_spaceFormatter],
          onChanged: (_) => _preview(_draft),
          decoration: InputDecoration(
            labelText: widget.label,
            border: const OutlineInputBorder(),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          spacing: editorSpacing,
          children: [
            Expanded(
              child: Wrap(
                spacing: editorSpacing,
                runSpacing: editorSpacing,
                children: [
                  for (final size in widget.fontSizes)
                    ChoiceChip(
                      label: Text(size.toInt().toString()),
                      showCheckmark: false,
                      selected: _draft.fontSize == size,
                      onSelected: enabled
                          ? (_) => _preview(_draft.copyWith(fontSize: size))
                          : null,
                    ),
                  for (final alignment in CaptionAlignment.values)
                    ChoiceChip(
                      label: Icon(
                        alignment == CaptionAlignment.left
                            ? Icons.format_align_left
                            : Icons.format_align_center,
                        size: 18,
                        semanticLabel: alignment == CaptionAlignment.left
                            ? 'Align left'
                            : 'Align center',
                      ),
                      showCheckmark: false,
                      tooltip: alignment == CaptionAlignment.left
                          ? 'Align left'
                          : 'Align center',
                      selected: _draft.alignment == alignment,
                      onSelected: enabled
                          ? (_) =>
                                _preview(_draft.copyWith(alignment: alignment))
                          : null,
                    ),
                ],
              ),
            ),
            IconButton.outlined(
              tooltip: 'Done',
              onPressed: enabled
                  ? () =>
                        widget.onSave(_draft.copyWith(text: _text.text.trim()))
                  : null,
              icon: const Icon(Icons.check),
            ),
            IconButton.outlined(
              tooltip: 'Close',
              onPressed: enabled ? widget.onClose : null,
              icon: const Icon(Icons.close),
            ),
            IconButton.outlined(
              tooltip: 'Clear',
              onPressed: enabled
                  ? () {
                      _text.clear();
                      _preview(_draft);
                    }
                  : null,
              icon: const Icon(Icons.backspace_outlined),
            ),
          ],
        ),
      ],
    );
  }
}
