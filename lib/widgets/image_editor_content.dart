import 'package:flutter/material.dart';

import '../editor_spacing.dart';

import '../image_editor_controller.dart';
import '../polaroid_caption.dart';
import '../polaroid_dimensions.dart';
import '../dialogue/dialogue_controller.dart';
import '../dialogue/dialogue_panel.dart';
import 'blur_controls.dart';
import 'caption_controls.dart';
import 'image_action_button.dart';

class ImageEditorContent extends StatelessWidget {
  const ImageEditorContent({
    super.key,
    required this.controller,
    required this.dialogues,
    required this.onChoose,
    required this.onExport,
  });

  final ImageEditorController controller;
  final DialogueController dialogues;
  final VoidCallback onChoose;
  final VoidCallback onExport;

  @override
  Widget build(BuildContext context) {
    final hasImage = controller.image != null;
    final canEdit = hasImage && !controller.isBusy;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: editorSpacing,
      children: [
        ImageActionButton(
          label: 'Choose Image',
          busyLabel: 'Opening image…',
          icon: Icons.photo_library_outlined,
          isBusy: controller.isLoading,
          onPressed: controller.isBusy ? null : onChoose,
        ),
        DialoguePanel(controller: dialogues, enabled: canEdit),
        CaptionControls(
          value: controller.caption,
          enabled: !controller.isBusy,
          onChanged: controller.setCaption,
        ),
        BlurControls(
          intensity: controller.blurIntensity,
          onChanged: canEdit ? controller.setBlurIntensity : null,
        ),
        ImageActionButton(
          label: 'Export $polaroidWidth*${polaroidHeightFor(controller.caption)}',
          busyLabel: 'Exporting…',
          icon: Icons.download_outlined,
          isBusy: controller.isExporting,
          onPressed: canEdit ? onExport : null,
        ),
      ],
    );
  }
}

