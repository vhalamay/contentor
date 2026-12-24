import 'dart:ui' show Offset, Rect;

import '../caption_settings.dart';
import 'grid_settings.dart';

const handleDialogueId = 'polaroid-handle';
const handleDialogueText = '@beaverly.hills.ua';
const dialogueFontSizes = <double>[36, 48, 60];

class Dialogue {
  Dialogue({
    required this.id,
    required String text,
    required this.row,
    required this.column,
    this.fontSize = 48,
    this.alignment = CaptionAlignment.center,
    this.inkBounds,
  }) : text = id == handleDialogueId ? handleDialogueText : text,
       center = Offset((column + 0.5) / gridSize, (row + 0.5) / gridSize);

  final String id;
  final String text;
  final int row;
  final int column;
  final double fontSize;
  final CaptionAlignment alignment;
  final Offset center;
  final Rect? inkBounds;
  bool get isHandle => id == handleDialogueId;

  Dialogue copyWith({
    String? text,
    int? row,
    int? column,
    double? fontSize,
    CaptionAlignment? alignment,
    Rect? inkBounds,
  }) => Dialogue(
    id: id,
    text: text ?? this.text,
    row: row ?? this.row,
    column: column ?? this.column,
    fontSize: fontSize ?? this.fontSize,
    alignment: alignment ?? this.alignment,
    inkBounds: inkBounds ?? (
      (text == null || text == this.text) &&
      (fontSize == null || fontSize == this.fontSize) &&
      (alignment == null || alignment == this.alignment) ? this.inkBounds : null
    ),
  );
}
