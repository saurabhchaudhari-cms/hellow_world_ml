import 'package:tflite_flutter/tflite_flutter.dart';

class YoloService {
  late Interpreter interpreter;

  Future loadModel() async {
    interpreter = await Interpreter.fromAsset(
      'models/yolo11l_int8.tflite',
      options: InterpreterOptions()..threads = 4,
    );
  }
}
