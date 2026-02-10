import 'dart:math';
import 'dart:ui';

class BoundingBox {
  final Rect rect;
  final String label;
  final double confidence;

  BoundingBox({
    required this.rect,
    required this.label,
    required this.confidence,
  });
}

List<BoundingBox> postprocess(
  List<dynamic> output,
  int originalImageWidth,
  int originalImageHeight,
) {
  final List<BoundingBox> boxes = [];
  final List<double> scores = [];
  final List<Rect> rects = [];

  final List<dynamic> predictions = output[0];

  final double modelWidth = 640.0;
  final double modelHeight = 640.0;

  final double scaleX = originalImageWidth / modelWidth;
  final double scaleY = originalImageHeight / modelHeight;

  for (var i = 0; i < predictions.length; i++) {
    final prediction = predictions[i] as List<dynamic>;

    final confidence = prediction[4] as double;
    if (confidence > 0.5) {
      // Find the class with the highest score
      double maxScore = 0.0;
      int bestClassIndex = -1;
      for (int j = 5; j < prediction.length; j++) {
        final score = prediction[j] as double;
        if (score > maxScore) {
          maxScore = score;
          bestClassIndex = j - 5;
        }
      }

      if (maxScore > 0.5) {
        final xCenter = (prediction[0] as double) * scaleX;
        final yCenter = (prediction[1] as double) * scaleY;
        final width = (prediction[2] as double) * scaleX;
        final height = (prediction[3] as double) * scaleY;

        final left = xCenter - width / 2;
        final top = yCenter - height / 2;

        rects.add(Rect.fromLTWH(left, top, width, height));
        scores.add(maxScore);
        boxes.add(
          BoundingBox(
            rect: Rect.fromLTWH(left, top, width, height),
            label: 'Class $bestClassIndex', // You can map this to actual class names
            confidence: maxScore,
          ),
        );
      }
    }
  }

  // Apply Non-Maximum Suppression
  final List<int> indices = nms(rects, scores, 0.45, 0.2);

  final List<BoundingBox> finalBoxes = [];
  for (int index in indices) {
    finalBoxes.add(boxes[index]);
  }

  return finalBoxes;
}

// Non-Maximum Suppression (NMS)
List<int> nms(List<Rect> boxes, List<double> scores, double iouThreshold, double confidenceThreshold) {
  final List<int> selectedIndices = [];
  final List<int> sortedIndices = List.generate(scores.length, (i) => i)
    ..sort((a, b) => scores[b].compareTo(scores[a]));

  final List<bool> selected = List.generate(scores.length, (i) => false);

  for (int i = 0; i < sortedIndices.length; i++) {
    final int index = sortedIndices[i];
    if (selected[index]) continue;

    if (scores[index] < confidenceThreshold) continue;

    selectedIndices.add(index);
    selected[index] = true;

    for (int j = i + 1; j < sortedIndices.length; j++) {
      final int otherIndex = sortedIndices[j];
      if (selected[otherIndex]) continue;

      final double iou = calculateIoU(boxes[index], boxes[otherIndex]);
      if (iou > iouThreshold) {
        selected[otherIndex] = true;
      }
    }
  }

  return selectedIndices;
}

double calculateIoU(Rect a, Rect b) {
  final double intersectionLeft = max(a.left, b.left);
  final double intersectionTop = max(a.top, b.top);
  final double intersectionRight = min(a.right, b.right);
  final double intersectionBottom = min(a.bottom, b.bottom);

  final double intersectionArea = max(0, intersectionRight - intersectionLeft) * max(0, intersectionBottom - intersectionTop);
  final double unionArea = a.width * a.height + b.width * b.height - intersectionArea;

  if (unionArea == 0) return 0;

  return intersectionArea / unionArea;
}
