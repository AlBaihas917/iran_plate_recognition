import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'prepared_image.dart';

class ImagePreprocessor {
  static const int inputSize = 640;

  Future<PreparedImage> prepare(String imagePath) async {
    final bytes = await File(imagePath).readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      throw Exception('Could not decode image');
    }

    final oriented = img.bakeOrientation(decoded);
    final originalWidth = oriented.width;
    final originalHeight = oriented.height;

    final scale = [
      inputSize / originalWidth,
      inputSize / originalHeight,
    ].reduce((a, b) => a < b ? a : b);

    final resizedWidth = (originalWidth * scale).round();
    final resizedHeight = (originalHeight * scale).round();

    final resized = img.copyResize(
      oriented,
      width: resizedWidth,
      height: resizedHeight,
      interpolation: img.Interpolation.linear,
    );

    final letterboxed = img.Image(width: inputSize, height: inputSize);
    img.fill(letterboxed, color: img.ColorRgb8(114, 114, 114));

    final padLeft = (inputSize - resizedWidth) ~/ 2;
    final padTop = (inputSize - resizedHeight) ~/ 2;

    img.compositeImage(
      letterboxed,
      resized,
      dstX: padLeft,
      dstY: padTop,
    );

    final inputData = Float32List(3 * inputSize * inputSize);
    const channelSize = inputSize * inputSize;

    for (int y = 0; y < inputSize; y++) {
      for (int x = 0; x < inputSize; x++) {
        final pixel = letterboxed.getPixel(x, y);
        final index = y * inputSize + x;
        inputData[index] = pixel.r.toDouble() / 255.0;
        inputData[channelSize + index] = pixel.g.toDouble() / 255.0;
        inputData[2 * channelSize + index] = pixel.b.toDouble() / 255.0;
      }
    }

    return PreparedImage(
      inputData: inputData,
      originalWidth: originalWidth,
      originalHeight: originalHeight,
      scaleX: resizedWidth / originalWidth,
      scaleY: resizedHeight / originalHeight,
      padLeft: padLeft,
      padTop: padTop,
    );
  }
}
