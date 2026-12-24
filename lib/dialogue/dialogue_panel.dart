import 'package:flutter/material.dart';

import '../caption_settings.dart';
import '../editor_spacing.dart';
import '../widgets/text_format_editor.dart';

import 'dialogue.dart';
import 'dialogue_controller.dart';

class DialoguePanel extends StatefulWidget {
  const DialoguePanel({
    super.key,
    required this.controller,
    required this.enabled,
    required this.caption,
    required this.captionEnabled,
    required this.onCaptionChanged,
    required this.onCaptionPreview,
  });

  final DialogueController controller;
  final bool enabled;
  final CaptionSettings caption;
  final bool captionEnabled;
  final ValueChanged<CaptionSettings> onCaptionChanged;
  final ValueChanged<CaptionSettings?> onCaptionPreview;

  @override
  State<DialoguePanel> createState() => _DialoguePanelState();
}

class _DialoguePanelState extends State<DialoguePanel> {
  bool _hasCaption = true;
  bool _editingCaption = false;

  void _selectCaption() {
    if (_editingCaption && widget.controller.selected == null) return;
    widget.onCaptionPreview(null);
    widget.controller.select(null);
    setState(() {
      _hasCaption = true;
      _editingCaption = true;
    });
  }

  void _deleteCaption() {
    setState(() {
      _hasCaption = false;
      _editingCaption = false;
    });
    widget.onCaptionChanged(const CaptionSettings());
    widget.onCaptionPreview(null);
  }

  void _closeEditor() {
    setState(() => _editingCaption = false);
    widget.onCaptionPreview(null);
    widget.controller.select(null);
  }

  Dialogue _applyFormatting(Dialogue item, CaptionSettings value) =>
      item.copyWith(
        text: value.text,
        fontSize: value.fontSize,
        alignment: value.alignment,
      );

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final enabled = widget.enabled;
    final selected = controller.selected;
    final dialogues = controller.items.where((item) => !item.isHandle).toList();
    final captionText = widget.caption.text.trim();
    final editingCaption = _editingCaption && selected == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: editorSpacing,
      children: [
        if (!_hasCaption)
          OutlinedButton.icon(
            onPressed: widget.captionEnabled ? _selectCaption : null,
            icon: const Icon(Icons.add),
            label: const Text('Add Caption'),
          ),
        Wrap(
          spacing: editorSpacing,
          runSpacing: editorSpacing,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (_hasCaption)
              InputChip(
                label: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 200),
                  child: Text(
                    captionText.isEmpty ? 'Caption' : 'Caption · $captionText',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                selected: editingCaption,
                onSelected: widget.captionEnabled
                    ? (_) => _selectCaption()
                    : null,
                onDeleted: widget.captionEnabled ? _deleteCaption : null,
              ),
            for (final item in dialogues)
              InputChip(
                label: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 200),
                  child: Text(
                    '${item.row + 1}×${item.column + 1} · '
                    '${item.text.isEmpty ? 'Empty dialogue' : item.text}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                selected: selected?.id == item.id,
                onSelected: enabled
                    ? (_) {
                        setState(() => _editingCaption = false);
                        widget.onCaptionPreview(null);
                        controller.select(item.id);
                      }
                    : null,
                onDeleted: enabled
                    ? () {
                        if (selected?.id == item.id) _closeEditor();
                        controller.delete(item.id);
                      }
                    : null,
              ),
            IconButton.outlined(
              tooltip: 'Add Dialogue',
              onPressed: enabled
                  ? () {
                      setState(() => _editingCaption = false);
                      widget.onCaptionPreview(null);
                      controller.add();
                    }
                  : null,
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        if (editingCaption || selected != null) ...[
          TextFormatEditor(
            key: ValueKey(selected?.id),
            label: selected == null ? 'Caption' : 'Dialogue text',
            fontSizes: selected == null ? captionFontSizes : dialogueFontSizes,
            value: selected == null
                ? widget.caption
                : CaptionSettings(
                    text: selected.text,
                    fontSize: selected.fontSize,
                    alignment: selected.alignment,
                  ),
            enabled: editingCaption ? widget.captionEnabled : enabled,
            onClose: _closeEditor,
            onPreview: (value) {
              if (selected == null) {
                widget.onCaptionPreview(value);
              } else {
                controller.previewDraft(_applyFormatting(selected, value));
              }
            },
            onSave: (value) {
              if (selected == null) {
                widget.onCaptionChanged(value);
              } else {
                controller.update(_applyFormatting(selected, value));
              }
              _closeEditor();
            },
          ),
        ],
      ],
    );
  }
}
