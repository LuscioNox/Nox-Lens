import 'dart:ui';

class OcrTextBlock {
  final String id;
  final String text;
  final Rect boundingBox;
  final bool isSelected;

  const OcrTextBlock({
    required this.id,
    required this.text,
    required this.boundingBox,
    this.isSelected = false,
  });

  OcrTextBlock copyWith({
    String? id,
    String? text,
    Rect? boundingBox,
    bool? isSelected,
  }) {
    return OcrTextBlock(
      id: id ?? this.id,
      text: text ?? this.text,
      boundingBox: boundingBox ?? this.boundingBox,
      isSelected: isSelected ?? this.isSelected,
    );
  }
}
