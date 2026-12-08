import 'image_preprocessor.dart';
import 'onnx_inference_service.dart';
import 'plate_class_mapper.dart';
import 'plate_detector.dart';
import 'plate_text_formatter.dart';
import 'plate_detection.dart';

export 'plate_character.dart';
export 'plate_detection.dart';

class PlateRecognitionService {
  final ImagePreprocessor _preprocessor = ImagePreprocessor();
  final OnnxInferenceService _inference = OnnxInferenceService();
  final PlateDetector _detector = PlateDetector();
  final PlateTextFormatter _formatter = PlateTextFormatter(
    mapper: PlateClassMapper(),
  );

  bool get isModelLoaded => _inference.isModelLoaded;
  List<String> get inputNames => _inference.inputNames;
  List<String> get outputNames => _inference.outputNames;

  Future<void> loadModel() => _inference.loadModel();

  Future<PlateDetection?> detectPlate(String imagePath) async {
    if (!isModelLoaded) {
      throw Exception('YOLO model is not loaded');
    }

    final prepared = await _preprocessor.prepare(imagePath);
    print('Original image size: '
        '${prepared.originalWidth}x${prepared.originalHeight}');

    final output = await _inference.run(
      prepared.inputData.map((value) => value.toDouble()).toList(),
    );

    final detection = _detector.detect(output, prepared);
    if (detection == null) return null;

    final recognizedText = _formatter.format(detection.characters);
    print('================================');
    print('RECOGNIZED PLATE: $recognizedText');
    print('================================');

    return PlateDetection(
      x: detection.x,
      y: detection.y,
      width: detection.width,
      height: detection.height,
      confidence: detection.confidence,
      imageWidth: detection.imageWidth,
      imageHeight: detection.imageHeight,
      characters: detection.characters,
      recognizedText: recognizedText,
    );
  }

  Future<void> dispose() => _inference.dispose();
}
