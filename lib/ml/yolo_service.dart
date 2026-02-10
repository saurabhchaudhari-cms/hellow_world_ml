import 'package:tflite_flutter/tflite_flutter.dart';

class YoloService {
  late Interpreter _interpreter;

  Future<void> loadModel() async {
    _interpreter = await Interpreter.fromAsset(
      'lib/models/yolo11l_int8.tflite',
      options: InterpreterOptions()..threads = 4,
    );
  }

  Interpreter get interpreter => _interpreter;

  List<dynamic> runInference(List<List<List<double>>> image) {
    final output = List.filled(1 * 25200 * 85, 0.0).reshape([1, 25200, 85]);
    _interpreter.run([image], output);
    return output;
  }

  void close() {
    _interpreter.close();
  }
}
