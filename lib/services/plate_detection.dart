import 'plate_character.dart';

class PlateDetection {
  final double x;
  final double y;
  final double width;
  final double height;
  final double confidence;
  final int imageWidth;
  final int imageHeight;
  final List<PlateCharacterDetection> characters;
  final String recognizedText;

  const PlateDetection({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.confidence,
    required this.imageWidth,
    required this.imageHeight,
    this.characters = const [],
    this.recognizedText = '',
  });
}
