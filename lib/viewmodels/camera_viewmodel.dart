import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/camera_service.dart';
import '../services/plate_recognition_service.dart';

class CameraViewModel extends ChangeNotifier {
  final CameraService _cameraService = CameraService();

  final PlateRecognitionService _plateRecognitionService =
      PlateRecognitionService();

  bool isLoading = true;
  bool isTakingPicture = false;

  String? errorMessage;
  String? imagePath;

  PlateDetection? plateDetection;

  CameraService get cameraService => _cameraService;

  bool get isModelLoaded => _plateRecognitionService.isModelLoaded;

  Future<void> initializeCamera() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await _cameraService.initialize();

      await _plateRecognitionService.loadModel();
    } catch (e) {
      errorMessage = e.toString();
      print('Initialization error: $e');
    }

    isLoading = false;
    notifyListeners();
  }

  Future<void> takePicture() async {
    if (isTakingPicture) return;

    isTakingPicture = true;
    errorMessage = null;
    plateDetection = null;
    notifyListeners();

    try {
      final image = await _cameraService.takePicture();

      imagePath = image.path;

      print('Image captured: ${image.path}');
      print('Starting plate recognition...');

      plateDetection = await _plateRecognitionService.detectPlate(image.path);

      if (plateDetection != null) {
        print(
          'Plate detected with confidence: '
          '${plateDetection!.confidence}',
        );
      } else {
        print('No plate detected');
      }

      print('Plate recognition finished');
    } catch (e) {
      errorMessage = e.toString();
      print('Plate recognition error: $e');
    }

    isTakingPicture = false;
    notifyListeners();
  }

  void retakePicture() {
    imagePath = null;
    plateDetection = null;
    errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(_cameraService.dispose());
    unawaited(_plateRecognitionService.dispose());

    super.dispose();
  }
}
