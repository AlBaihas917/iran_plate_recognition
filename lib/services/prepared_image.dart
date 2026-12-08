import 'dart:typed_data';

class PreparedImage {
  final Float32List inputData;
  final int originalWidth;
  final int originalHeight;
  final double scaleX;
  final double scaleY;
  final int padLeft;
  final int padTop;

  const PreparedImage({
    required this.inputData,
    required this.originalWidth,
    required this.originalHeight,
    required this.scaleX,
    required this.scaleY,
    required this.padLeft,
    required this.padTop,
  });
}
