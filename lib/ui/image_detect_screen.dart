import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:hello_world/ml/yolo_service.dart';
import 'package:hello_world/ml/pre_process.dart';
import 'package:hello_world/ml/post_process.dart';

class ImageDetectScreen extends StatefulWidget {
  const ImageDetectScreen({super.key});

  @override
  State<ImageDetectScreen> createState() => _ImageDetectScreenState();
}

class _ImageDetectScreenState extends State<ImageDetectScreen> {
  final YoloService _yoloService = YoloService();
  List<BoundingBox> _boxes = [];
  ui.Image? _uiImage;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _yoloService.loadModel().then((_) {
      setState(() {
        _isLoading = false;
      });
    });
  }

  @override
  void dispose() {
    _yoloService.close();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery);

    if (file == null) {
      return;
    }

    setState(() {
      _isLoading = true;
      _boxes = [];
      _uiImage = null;
    });

    final preprocessedImage = await preprocessImage(file);
    final output = _yoloService.runInference(preprocessedImage);

    final imageBytes = await file.readAsBytes();
    final decodedImage = await decodeImageFromList(imageBytes);

    final boxes = postprocess(output, decodedImage.width, decodedImage.height);

    setState(() {
      _uiImage = decodedImage;
      _boxes = boxes;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Image Detection'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: _uiImage == null
                  ? const Text('Pick an image to start.')
                  : FittedBox(
                      child: SizedBox(
                        width: _uiImage!.width.toDouble(),
                        height: _uiImage!.height.toDouble(),
                        child: CustomPaint(
                          painter: BoundingBoxPainter(
                            image: _uiImage!,
                            boxes: _boxes,
                          ),
                        ),
                      ),
                    ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _pickImage,
        tooltip: 'Pick Image',
        child: const Icon(Icons.image),
      ),
    );
  }
}

class BoundingBoxPainter extends CustomPainter {
  final ui.Image image;
  final List<BoundingBox> boxes;

  BoundingBoxPainter({required this.image, required this.boxes});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawImage(image, Offset.zero, Paint());

    for (final box in boxes) {
      final paint = Paint()
        ..color = Colors.red
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;

      canvas.drawRect(box.rect, paint);

      final textPainter = TextPainter(
        text: TextSpan(
          text: '${box.label} ${(box.confidence * 100).toStringAsFixed(2)}%',
          style: const TextStyle(
            color: Colors.white,
            backgroundColor: Colors.red,
            fontSize: 12,
          ),
        ),
        textDirection: TextDirection.ltr,
      );

      textPainter.layout(minWidth: 0, maxWidth: size.width);
      textPainter.paint(canvas, box.rect.topLeft);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}