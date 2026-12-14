import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';

class NaturePrediction {
  const NaturePrediction(this.label, this.confidence);
  final String label;
  final double confidence;

  String? get category => categoryFor(label);
  bool get isReliable => category != null && confidence >= .75;

  static String? categoryFor(String label) =>
      switch (label.toLowerCase().trim()) {
        'tree' || 'forest' || 'wood' || 'branch' => 'Pokok',
        'flower' || 'petal' => 'Bunga',
        'insect' || 'butterfly' || 'moth' || 'bee' || 'beetle' => 'Serangga',
        'bird' || 'parrot' => 'Burung',
        _ => null,
      };

  String get displayName => switch (label.toLowerCase().trim()) {
    'tree' => 'Pokok',
    'forest' => 'Hutan',
    'wood' => 'Kayu',
    'branch' => 'Dahan',
    'flower' => 'Bunga',
    'petal' => 'Kelopak',
    'insect' => 'Serangga',
    'butterfly' => 'Rama-rama',
    'moth' => 'Gegat',
    'bee' => 'Lebah',
    'beetle' => 'Kumbang',
    'bird' => 'Burung',
    'parrot' => 'Burung kakak tua',
    _ => label,
  };

  static NaturePrediction? select(Iterable<NaturePrediction> labels) {
    final candidates =
        labels
            .where(
              (p) =>
                  p.category != null &&
                  p.confidence.isFinite &&
                  p.confidence >= 0 &&
                  p.confidence <= 1,
            )
            .toList()
          ..sort((a, b) => b.confidence.compareTo(a.confidence));
    return candidates.isEmpty ? null : candidates.first;
  }
}

class RecognitionFailure implements Exception {
  const RecognitionFailure(this.message, {this.invalidImage = false});
  final String message;
  final bool invalidImage;
  @override
  String toString() => message;
}

/// Bundled ML Kit base model. Inference never uploads the photograph.
class NatureRecognitionService {
  NatureRecognitionService({
    this.inferenceTimeout = const Duration(seconds: 25),
  });
  final Duration inferenceTimeout;
  Future<NaturePrediction?> recognize(String path) async {
    final file = File(path);
    if (!await file.exists() ||
        await file.length() == 0 ||
        await file.length() >= 10 * 1024 * 1024) {
      throw const RecognitionFailure(
        'Pilih gambar yang sah, kurang daripada 10 MB.',
        invalidImage: true,
      );
    }
    try {
      final codec = await ui.instantiateImageCodec(
        await file.readAsBytes(),
        targetWidth: 1024,
      );
      try {
        final frame = await codec.getNextFrame();
        frame.image.dispose();
      } finally {
        codec.dispose();
      }
    } catch (_) {
      throw const RecognitionFailure(
        'Gambar rosak atau format tidak disokong. Ambil gambar semula.',
        invalidImage: true,
      );
    }
    final labeler = ImageLabeler(
      options: ImageLabelerOptions(confidenceThreshold: .25),
    );
    try {
      final labels = await labeler
          .processImage(InputImage.fromFilePath(path))
          .timeout(inferenceTimeout);
      return NaturePrediction.select(
        labels.map((l) => NaturePrediction(l.label, l.confidence)),
      );
    } on TimeoutException {
      throw const RecognitionFailure(
        'Analisis mengambil masa terlalu lama. Cuba lagi.',
      );
    } catch (_) {
      throw const RecognitionFailure(
        'AI tidak dapat menganalisis gambar. Cuba lagi atau catat secara manual.',
      );
    } finally {
      try {
        await labeler.close().timeout(const Duration(seconds: 3));
      } catch (_) {
        /* Preserve the inference error. */
      }
    }
  }
}
