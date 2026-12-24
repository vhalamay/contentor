import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../caption_settings.dart';
import '../polaroid_dimensions.dart';
import 'dialogue.dart';
import 'dialogue_bubble.dart';
import 'dialogue_appearance.dart';
import 'watermark_appearance.dart';

TextPainter layoutDialogue(Dialogue item) => TextPainter(
  text: TextSpan(
    text: item.text,
    style: item.isHandle
        ? watermarkTextStyle : dialogueTextStyle.copyWith(fontSize: item.fontSize),
  ),
  textAlign: item.alignment == CaptionAlignment.left
      ? TextAlign.left : TextAlign.center,
  textDirection: TextDirection.ltr,
  locale: const Locale('uk'),
  textScaler: TextScaler.noScaling,
)..layout(maxWidth: polaroidImageRect.width * dialogueMaxWidthFraction);

Offset dialogueOrigin(Dialogue item, TextPainter painter) {
  final bounds = dialogueTextBounds(item, painter);
  return Offset(
    polaroidImageRect.left + item.center.dx * polaroidImageRect.width - bounds.center.dx,
    polaroidImageRect.top + item.center.dy * polaroidImageRect.height - bounds.center.dy,
  );
}

Rect dialogueTextBounds(Dialogue item, TextPainter painter) =>
    item.inkBounds ?? (Offset.zero & painter.size);

void paintDialogues(Canvas canvas, List<Dialogue> items) {
  canvas.save();
  canvas.clipRect(polaroidImageRect);
  for (final item in items) {
    final painter = layoutDialogue(item);
    try {
      if (item.isHandle) {
        canvas.save();
        canvas.translate(
          polaroidImageRect.right - watermarkRightInset - painter.height,
          polaroidImageRect.bottom - watermarkBottomInset,
        );
        canvas.rotate(-math.pi / 2);
        painter.paint(canvas, Offset.zero);
        canvas.restore();
      } else {
        final origin = dialogueOrigin(item, painter);
        final bounds = dialogueTextBounds(item, painter).shift(origin);
        paintDialogueBubble(canvas, dialogueBubbleBounds(bounds.topLeft, bounds.size));
        painter.paint(canvas, origin);
      }
    } finally {
      painter.dispose();
    }
  }
  canvas.restore();
}

String? hitDialogue(Offset point, List<Dialogue> items) {
  if (!polaroidImageRect.contains(point)) return null;
  for (final item in items.reversed) {
    if (item.isHandle) continue;
    final painter = layoutDialogue(item);
    try {
      final origin = dialogueOrigin(item, painter);
      final bounds = dialogueTextBounds(item, painter).shift(origin);
      if (dialogueBubbleBounds(bounds.topLeft, bounds.size).contains(point)) {
        return item.id;
      }
    } finally {
      painter.dispose();
    }
  }
  return null;
}
