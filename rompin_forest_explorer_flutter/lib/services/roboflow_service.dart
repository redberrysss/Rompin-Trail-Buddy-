import 'nature_recognition_service.dart';

/// Compatibility adapter for older callers; inference uses bundled ML Kit.
class RoboflowService {
  static final RoboflowService instance = RoboflowService._();
  RoboflowService._();

  Future<Map<String, dynamic>?> classifyImage(String imagePath) async {
    final prediction = await NatureRecognitionService().recognize(imagePath);
    if (prediction == null) return null;
    return {
      'label': prediction.label,
      'category': prediction.category,
      'confidence': prediction.confidence,
      'isReliable': prediction.isReliable,
    };
  }
}
