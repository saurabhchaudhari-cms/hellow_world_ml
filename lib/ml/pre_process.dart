import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

Future<List<List<List<double>>>> preprocessImage(XFile imageFile) async {
  debugPrint('Preprocessing image: ${imageFile.name}');

  final bytes = await imageFile.readAsBytes();
  final image = img.decodeImage(bytes);

  if (image == null) {
    throw Exception('Could not decode image');
  }

  // Resize the image to the model's expected input size, e.g., 640x640
  final resizedImage = img.copyResize(image, width: 640, height: 640);

  // Convert the image to a format suitable for the model
  // e.g., a 3D list of normalized pixel values
  final imageMatrix = List.generate(
    resizedImage.height,
    (y) => List.generate(
      resizedImage.width,
      (x) {
        final pixel = resizedImage.getPixel(x, y);
        return [pixel.r / 255.0, pixel.g / 255.0, pixel.b / 255.0];
      },
    ),
  );

  return imageMatrix;
}

