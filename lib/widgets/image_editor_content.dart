import 'package:flutter/material.dart';

import '../editor_spacing.dart';

import '../image_editor_controller.dart';
import '../polaroid_caption.dart';
import '../polaroid_dimensions.dart';
import '../dialogue/dialogue_controller.dart';
import '../dialogue/dialogue_panel.dart';
import 'blur_controls.dart';
import 'image_action_button.dart';
import 'post_metadata_section.dart';

class ImageEditorContent extends StatefulWidget {
  const ImageEditorContent({
    super.key,
    required this.controller,
    required this.dialogues,
    required this.onChoose,
    required this.onExport,
    required this.onSettings,
  });

  final ImageEditorController controller;
  final DialogueController dialogues;
  final VoidCallback onChoose;
  final VoidCallback onExport;
  final VoidCallback onSettings;

  @override
  State<ImageEditorContent> createState() => _ImageEditorContentState();
}

class _ImageEditorContentState extends State<ImageEditorContent> {
  final _metadata = GlobalKey<PostMetadataSectionState>();

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final hasImage = controller.image != null;
    final canEdit = hasImage && !controller.isBusy;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: editorSpacing,
      children: [
        Row(
          spacing: editorSpacing,
          children: [
            Expanded(
              child: ImageActionButton(
                label: 'Choose Image',
                busyLabel: 'Opening image…',
                icon: Icons.photo_library_outlined,
                isBusy: controller.isLoading,
                onPressed: controller.isBusy ? null : widget.onChoose,
              ),
            ),
            Expanded(
              child: ImageActionButton(
                label: 'Export $polaroidWidth*${polaroidHeightFor(controller.caption)}',
                busyLabel: 'Exporting…',
                icon: Icons.download_outlined,
                isBusy: controller.isExporting,
                onPressed: canEdit ? widget.onExport : null,
              ),
            ),
            IconButton(
              tooltip: 'Settings',
              icon: const Icon(Icons.settings_outlined),
              onPressed: widget.onSettings,
            ),
            IconButton(
              tooltip: 'Randomize All',
              icon: const Icon(Icons.shuffle),
              onPressed: () => _metadata.currentState?.randomizeAll(),
            ),
          ],
        ),
        DialoguePanel(
          controller: widget.dialogues,
          enabled: canEdit,
          caption: controller.caption,
          captionEnabled: !controller.isBusy,
          onCaptionChanged: controller.setCaption,
          onCaptionPreview: controller.previewCaptionDraft,
        ),
        BlurControls(
          intensity: controller.blurIntensity,
          onChanged: canEdit ? controller.setBlurIntensity : null,
        ),
        PostMetadataSection(key: _metadata),
      ],
    );
  }
}

