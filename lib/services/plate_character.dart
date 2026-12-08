class PlateCharacterDetection {
  final int classIndex;
  final double confidence;
  final double x;
  final double y;
  final double width;
  final double height;

  const PlateCharacterDetection({
    required this.classIndex,
    required this.confidence,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });
}
