import 'dart:async';
import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import '../services/managed_upload.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/nature_walk_state.dart';
import '../services/nature_walk_repository.dart';

class NatureWalkController extends ChangeNotifier {
  NatureWalkController({
    required this.participantId,
    required this.participantName,
    NatureWalkRepository? repository,
  }) : _repository = repository ?? NatureWalkRepository();

  final String participantId;
  final String participantName;
  final NatureWalkRepository _repository;
  final ImagePicker _picker = ImagePicker();
  final TextRecognizer _textRecognizer = TextRecognizer(
    script: TextRecognitionScript.latin,
  );

  NatureWalkState state = const NatureWalkState(items: NatureWalkItem.defaults);
  bool isLoading = true;
  bool isBusy = false;
  bool ocrEnabled = false;
  bool isReadingText = false;
  double uploadProgress = 0;
  File? previewImage;
  String? previewOcrText;
  String? errorMessage;
  bool _disposed = false;

  NatureWalkItem? get currentItem {
    final index = state.firstPendingIndex;
    return index < 0 ? null : state.items[index];
  }

  Future<void> initialize() async {
    isLoading = true;
    errorMessage = null;
    _notify();
    try {
      state = await _repository
          .loadOrStart(participantId)
          .timeout(const Duration(seconds: 12));
    } catch (error) {
      errorMessage = _message(error);
    } finally {
      isLoading = false;
      _notify();
    }
  }

  void toggleOcr(bool enabled) {
    if (isBusy) return;
    ocrEnabled = enabled;
    previewOcrText = null;
    _notify();
  }

  Future<void> takePhoto() async {
    if (isBusy || currentItem == null) return;
    errorMessage = null;
    isBusy = true;
    _notify();
    try {
      final permission = await Permission.camera.request();
      if (!permission.isGranted) {
        errorMessage = permission.isPermanentlyDenied
            ? 'Kebenaran kamera disekat. Buka Tetapan untuk membenarkannya.'
            : 'Kebenaran kamera diperlukan untuk mengambil gambar.';
        _notify();
        return;
      }
      if (_disposed) return;
      final image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 82,
        maxWidth: 1920,
        maxHeight: 1920,
      );
      if (image == null || _disposed) return;
      previewImage = File(image.path);
      previewOcrText = null;
      _notify();
      if (ocrEnabled) await _readText(image.path);
    } catch (error) {
      errorMessage = 'Kamera tidak dapat digunakan: ${_message(error)}';
      _notify();
    } finally {
      isBusy = false;
      _notify();
    }
  }

  Future<void> _readText(String path) async {
    isReadingText = true;
    _notify();
    try {
      final result = await _textRecognizer.processImage(
        InputImage.fromFilePath(path),
      );
      previewOcrText = result.text.trim();
      if (previewOcrText!.isEmpty) {
        errorMessage = 'Tiada teks ditemui. Gambar masih boleh digunakan.';
      }
    } catch (error) {
      errorMessage = 'OCR gagal: ${_message(error)}';
    } finally {
      isReadingText = false;
      _notify();
    }
  }

  void retake() {
    if (isBusy) return;
    previewImage = null;
    previewOcrText = null;
    errorMessage = null;
    _notify();
  }

  Future<bool> usePhoto() async {
    final item = currentItem;
    final file = previewImage;
    if (item == null || file == null || isBusy) return false;
    return _guarded(() async {
      final path = 'users/$participantId/activity_1/${item.id}.jpg';
      final reference = FirebaseStorage.instance.ref().child(path);
      final url = await ManagedUpload.send(
        reference,
        file: file,
        metadata: SettableMetadata(contentType: 'image/jpeg'),
        onProgress: (value) {
          uploadProgress = value;
          _notify();
        },
      );
      if (_disposed) return;
      final processed = item.copyWith(
        status: ObservationStatus.completed,
        completionMethod: 'camera',
        imageUrl: url,
        storagePath: path,
        ocrEnabled: ocrEnabled,
        ocrText: previewOcrText,
        completedAt: DateTime.now(),
      );
      await _persist(processed);
      previewImage = null;
      previewOcrText = null;
    });
  }

  Future<bool> completeManually() async {
    final item = currentItem;
    if (item == null || isBusy) return false;
    return _guarded(() async {
      await _persist(
        item.copyWith(
          status: ObservationStatus.completed,
          completionMethod: 'manual',
          manualValue: item.name,
          completedAt: DateTime.now(),
        ),
      );
    });
  }

  Future<bool> skipCurrent() async {
    final item = currentItem;
    if (item == null || isBusy) return false;
    return _guarded(() async {
      await _persist(
        item.copyWith(
          status: ObservationStatus.skipped,
          completionMethod: 'skipped',
        ),
      );
    });
  }

  Future<void> _persist(NatureWalkItem processed) async {
    final items = state.items
        .map((item) => item.id == processed.id ? processed : item)
        .toList();
    final nextState = NatureWalkState(
      items: items,
      startedAt: state.startedAt,
      completedAt: state.completedAt,
    );
    await _repository.saveProcessedItem(
      state: nextState,
      item: processed,
      participantName: participantName,
    );
    state = nextState;
  }

  Future<bool> finalize() => _guarded(() async {
    state = await _repository.load(participantId);
    if (!state.isComplete) {
      throw StateError('Masih terdapat item pemerhatian yang belum diproses.');
    }
    await _repository.finalize(state);
    state = await _repository.load(participantId);
  });

  Future<bool> _guarded(Future<void> Function() action) async {
    if (isBusy) return false;
    isBusy = true;
    uploadProgress = 0;
    errorMessage = null;
    _notify();
    try {
      await action();
      return true;
    } catch (error, stackTrace) {
      debugPrint('[NatureWalkController] $error');
      debugPrintStack(stackTrace: stackTrace);
      errorMessage = _message(error);
      return false;
    } finally {
      isBusy = false;
      uploadProgress = 0;
      _notify();
    }
  }

  String _message(Object error) => error
      .toString()
      .replaceFirst('Bad state: ', '')
      .replaceFirst('Exception: ', '');

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_textRecognizer.close().catchError((Object error) {}));
    super.dispose();
  }
}
