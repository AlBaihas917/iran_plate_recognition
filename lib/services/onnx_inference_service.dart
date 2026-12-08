import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';

class OnnxInferenceService {
  final OnnxRuntime _runtime = OnnxRuntime();
  OrtSession? _session;

  bool get isModelLoaded => _session != null;
  List<String> get inputNames => _session?.inputNames ?? [];
  List<String> get outputNames => _session?.outputNames ?? [];

  Future<void> loadModel() async {
    if (_session != null) return;

    _session = await _runtime.createSessionFromAsset(
      'assets/models/iran_lpr_yolov8_640.onnx',
    );

    print('YOLO model loaded successfully');
    print('Input names: ${_session!.inputNames}');
    print('Output names: ${_session!.outputNames}');
    print('Input info: ${await _session!.getInputInfo()}');
    print('Output info: ${await _session!.getOutputInfo()}');
  }

  Future<List<double>> run(List<double> inputData) async {
    final session = _session;
    if (session == null) {
      throw Exception('YOLO model is not loaded');
    }

    final inputTensor = await OrtValue.fromList(
      inputData,
      [1, 3, 640, 640],
    );

    Map<String, OrtValue>? outputs;
    try {
      outputs = await session.run({'images': inputTensor});
      final outputTensor = outputs['output0'];
      if (outputTensor == null) {
        throw Exception('YOLO output not found');
      }
      print('Inference completed');
      print('Output shape: ${outputTensor.shape}');
      final flattened = await outputTensor.asFlattenedList();
      return flattened.map((value) => (value as num).toDouble()).toList();
    } finally {
      await inputTensor.dispose();
      if (outputs != null) {
        for (final tensor in outputs.values) {
          await tensor.dispose();
        }
      }
    }
  }

  Future<void> dispose() async {
    await _session?.close();
    _session = null;
  }
}
