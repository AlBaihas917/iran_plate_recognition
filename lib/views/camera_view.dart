import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../services/plate_recognition_service.dart';
import '../viewmodels/camera_viewmodel.dart';

class CameraView extends StatefulWidget {
  const CameraView({super.key});

  @override
  State<CameraView> createState() => _CameraViewState();
}

class _CameraViewState extends State<CameraView> {
  late final CameraViewModel viewModel;

  @override
  void initState() {
    super.initState();
    viewModel = CameraViewModel();
    viewModel.initializeCamera();
  }

  @override
  void dispose() {
    viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Capture License Plate')),
      body: AnimatedBuilder(
        animation: viewModel,
        builder: (context, child) {
          if (viewModel.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (viewModel.errorMessage != null && viewModel.imagePath == null) {
            return Center(
              child: Text(viewModel.errorMessage!, textAlign: TextAlign.center),
            );
          }

          return Column(
            children: [
              Expanded(
                child: Center(
                  child:
                      viewModel.imagePath == null
                          ? CameraPreview(viewModel.cameraService.controller!)
                          : LayoutBuilder(
                            builder: (context, constraints) {
                              final detection = viewModel.plateDetection;

                              final imageWidth = detection?.imageWidth ?? 640;
                              final imageHeight = detection?.imageHeight ?? 640;

                              final ratio = imageWidth / imageHeight;

                              double width = constraints.maxWidth;
                              double height = width / ratio;

                              if (height > constraints.maxHeight) {
                                height = constraints.maxHeight;
                                width = height * ratio;
                              }

                              return SizedBox(
                                width: width,
                                height: height,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Image.file(
                                      File(viewModel.imagePath!),
                                      fit: BoxFit.fill,
                                    ),
                                    if (detection != null)
                                      CustomPaint(
                                        painter: PlateBoxPainter(detection),
                                      ),
                                  ],
                                ),
                              );
                            },
                          ),
                ),
              ),

              if (viewModel.imagePath != null) _buildRecognitionResult(),

              Padding(
                padding: const EdgeInsets.all(20),
                child: SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton.icon(
                    onPressed:
                        viewModel.isTakingPicture
                            ? null
                            : viewModel.imagePath == null
                            ? viewModel.takePicture
                            : viewModel.retakePicture,
                    icon: Icon(
                      viewModel.imagePath == null
                          ? Icons.camera_alt
                          : Icons.refresh,
                    ),
                    label: Text(
                      viewModel.isTakingPicture
                          ? 'Processing Image...'
                          : viewModel.imagePath == null
                          ? 'Take Picture'
                          : 'Retake Picture',
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildRecognitionResult() {
    final detection = viewModel.plateDetection;

    if (viewModel.isTakingPicture) {
      return const Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 10),
            Text('Recognizing license plate...'),
          ],
        ),
      );
    }

    if (detection == null) {
      return const Padding(
        padding: EdgeInsets.all(20),
        child: Text(
          'No license plate detected.',
          style: TextStyle(
            color: Colors.red,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    }

    final plateText = detection.recognizedText;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.green.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green),
      ),
      child: Column(
        children: [
          const Text(
            'Recognized License Plate',
            style: TextStyle(
              color: Colors.green,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            plateText.isEmpty ? 'Text not recognized' : plateText,
            textDirection: TextDirection.rtl,
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Detection confidence: '
            '${(detection.confidence * 100).toStringAsFixed(1)}%',
            style: const TextStyle(color: Colors.grey, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class PlateBoxPainter extends CustomPainter {
  final PlateDetection detection;

  PlateBoxPainter(this.detection);

  @override
  void paint(Canvas canvas, Size size) {
    final scaleX = size.width / detection.imageWidth;
    final scaleY = size.height / detection.imageHeight;

    final rect = Rect.fromLTWH(
      detection.x * scaleX,
      detection.y * scaleY,
      detection.width * scaleX,
      detection.height * scaleY,
    );

    final paint =
        Paint()
          ..color = Colors.green
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3;

    canvas.drawRect(rect, paint);

    final textPainter = TextPainter(
      text: TextSpan(
        text: 'Plate ${(detection.confidence * 100).toStringAsFixed(1)}%',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    textPainter.layout();

    final labelBackground = Paint()..color = Colors.green;

    final labelRect = Rect.fromLTWH(
      rect.left,
      (rect.top - textPainter.height - 6).clamp(0.0, size.height).toDouble(),
      textPainter.width + 8,
      textPainter.height + 6,
    );

    canvas.drawRect(labelRect, labelBackground);

    textPainter.paint(canvas, Offset(labelRect.left + 4, labelRect.top + 3));
  }

  @override
  bool shouldRepaint(covariant PlateBoxPainter oldDelegate) {
    return oldDelegate.detection != detection;
  }
}
