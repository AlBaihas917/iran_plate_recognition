import '../services/plate_character.dart';
import '../services/plate_detection.dart';
import '../services/prepared_image.dart';

class _Candidate {
  final int classIndex;
  final double confidence;
  final double x;
  final double y;
  final double width;
  final double height;

  const _Candidate({
    required this.classIndex,
    required this.confidence,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  double get right => x + width;
  double get bottom => y + height;
}

class PlateDetector {
  static const int numberOfCandidates = 8400;
  static const int numberOfClasses = 41;

  double _iou(_Candidate a, _Candidate b) {
    final left = a.x > b.x ? a.x : b.x;
    final top = a.y > b.y ? a.y : b.y;
    final right = a.right < b.right ? a.right : b.right;
    final bottom = a.bottom < b.bottom ? a.bottom : b.bottom;
    final w = right - left;
    final h = bottom - top;
    if (w <= 0 || h <= 0) return 0;
    final intersection = w * h;
    final union = a.width * a.height + b.width * b.height - intersection;
    return union <= 0 ? 0 : intersection / union;
  }

  List<_Candidate> _applyNms(
    List<_Candidate> candidates, {
    double iouThreshold = 0.50,
    int maxDetections = 40,
  }) {
    candidates.sort((a, b) => b.confidence.compareTo(a.confidence));
    final selected = <_Candidate>[];

    for (final candidate in candidates) {
      var suppressed = false;
      for (final accepted in selected) {
        if (_iou(candidate, accepted) > iouThreshold) {
          suppressed = true;
          break;
        }
      }
      if (!suppressed) selected.add(candidate);
      if (selected.length >= maxDetections) break;
    }
    return selected;
  }

  PlateDetection? detect(
    List<double> outputData,
    PreparedImage prepared,
  ) {
    if (outputData.length < numberOfCandidates * (4 + numberOfClasses)) {
      throw Exception('Unexpected YOLO output length: ${outputData.length}');
    }

    const plateClassIndex = 0;
    const plateConfidenceThreshold = 0.10;
    var maxConfidence = 0.0;
    var bestIndex = -1;

    for (int i = 0; i < numberOfCandidates; i++) {
      final confidence = outputData[
        (4 + plateClassIndex) * numberOfCandidates + i
      ];
      if (confidence > maxConfidence) {
        maxConfidence = confidence;
        bestIndex = i;
      }
    }

    print('Best class: $plateClassIndex');
    print('Best confidence: $maxConfidence');
    print('Best candidate index: $bestIndex');

    if (bestIndex < 0 || maxConfidence < plateConfidenceThreshold) {
      print('No license plate detected');
      return null;
    }

    final centerX = outputData[bestIndex];
    final centerY = outputData[numberOfCandidates + bestIndex];
    final boxWidth = outputData[2 * numberOfCandidates + bestIndex];
    final boxHeight = outputData[3 * numberOfCandidates + bestIndex];

    final boxLeft = centerX - boxWidth / 2;
    final boxTop = centerY - boxHeight / 2;

    final plateLeft = (boxLeft - prepared.padLeft) / prepared.scaleX;
    final plateTop = (boxTop - prepared.padTop) / prepared.scaleY;
    final plateWidth = boxWidth / prepared.scaleX;
    final plateHeight = boxHeight / prepared.scaleY;

    print('Plate box: x=$plateLeft, y=$plateTop, '
        'w=$plateWidth, h=$plateHeight');

    const characterConfidenceThreshold = 0.10;
    final candidates = <_Candidate>[];

    for (int classIndex = 1; classIndex < numberOfClasses; classIndex++) {
      final classCandidates = <_Candidate>[];
      for (int i = 0; i < numberOfCandidates; i++) {
        final confidence = outputData[
          (4 + classIndex) * numberOfCandidates + i
        ];
        if (confidence < characterConfidenceThreshold) continue;

        final cx = outputData[i];
        final cy = outputData[numberOfCandidates + i];
        final w = outputData[2 * numberOfCandidates + i];
        final h = outputData[3 * numberOfCandidates + i];

        final x = (cx - w / 2 - prepared.padLeft) / prepared.scaleX;
        final y = (cy - h / 2 - prepared.padTop) / prepared.scaleY;
        final originalWidth = w / prepared.scaleX;
        final originalHeight = h / prepared.scaleY;
        final centerCharX = x + originalWidth / 2;
        final centerCharY = y + originalHeight / 2;

        if (centerCharX >= plateLeft &&
            centerCharX <= plateLeft + plateWidth &&
            centerCharY >= plateTop &&
            centerCharY <= plateTop + plateHeight) {
          classCandidates.add(_Candidate(
            classIndex: classIndex,
            confidence: confidence,
            x: x,
            y: y,
            width: originalWidth,
            height: originalHeight,
          ));
        }
      }
      candidates.addAll(classCandidates);
    }

    final filtered = _applyNms(candidates)
      ..sort((a, b) => a.x.compareTo(b.x));

    final characters = filtered.map((c) => PlateCharacterDetection(
      classIndex: c.classIndex,
      confidence: c.confidence,
      x: c.x,
      y: c.y,
      width: c.width,
      height: c.height,
    )).toList();

    print('Character candidates inside plate: ${characters.length}');
    return PlateDetection(
      x: plateLeft,
      y: plateTop,
      width: plateWidth,
      height: plateHeight,
      confidence: maxConfidence,
      imageWidth: prepared.originalWidth,
      imageHeight: prepared.originalHeight,
      characters: characters,
    );
  }
}
