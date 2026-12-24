import 'package:flutter/material.dart';

import '../editor_spacing.dart';

import '../caption_settings.dart';

class CaptionControls extends StatelessWidget {
  const CaptionControls({
    super.key, required this.value, required this.enabled, required this.onChanged,
  });

  final CaptionSettings value;
  final bool enabled;
  final ValueChanged<CaptionSettings> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: editorSpacing,
    children: [
      TextFormField(
        initialValue: value.text,
        enabled: enabled,
        minLines: 1,
        maxLines: 4,
        decoration: const InputDecoration(
          labelText: 'Caption', border: OutlineInputBorder(),
        ),
        onChanged: (text) => onChanged(value.copyWith(text: text)),
      ),
      Wrap(
        spacing: editorSpacing, runSpacing: editorSpacing,
        children: [
          for (final size in captionFontSizes)
            ChoiceChip(
              label: Text(size.toInt().toString()),
              showCheckmark: false,
              selected: value.fontSize == size,
              onSelected: enabled
                  ? (_) => onChanged(value.copyWith(fontSize: size)) : null,
            ),
          for (final alignment in CaptionAlignment.values)
            ChoiceChip(
              label: Icon(
                alignment == CaptionAlignment.left
                    ? Icons.format_align_left : Icons.format_align_center,
                size: 18,
                semanticLabel: alignment == CaptionAlignment.left
                    ? 'Align left' : 'Align center',
              ),
              showCheckmark: false,
              tooltip: alignment == CaptionAlignment.left
                  ? 'Align left' : 'Align center',
              selected: value.alignment == alignment,
              onSelected: enabled
                  ? (_) => onChanged(value.copyWith(alignment: alignment)) : null,
            ),
        ],
      ),
    ],
  );
}

