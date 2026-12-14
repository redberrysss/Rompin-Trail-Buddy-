import 'dart:async';
import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import '../services/managed_upload.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/treasure_hunt_state.dart';
import '../services/treasure_hunt_repository.dart';

class TreasureHuntController extends ChangeNotifier {
  TreasureHuntController({
    required this.participantId,
    required this.participantName,
    TreasureHuntRepository? repository,
  }) : _repository = repository ?? TreasureHuntRepository();
  final String participantId, participantName;
  final TreasureHuntRepository _repository;
  final ImagePicker _picker = ImagePicker();
  TreasureHuntState state = const TreasureHuntState(
    items: TreasureItem.defaults,
  );
  bool isLoading = true, isBusy = false;
  double uploadProgress = 0;
  File? previewImage;
  String? errorMessage;
  bool _disposed = false;
  TreasureItem? get currentItem {
    final i = state.firstPendingIndex;
    return i < 0 ? null : state.items[i];
  }

  Future<void> initialize() async {
    isLoading = true;
    _notify();
    try {
      state = await _repository
          .loadOrStart(participantId)
          .timeout(const Duration(seconds: 12));
    } catch (e, st) {
      debugPrint('[TreasureHunt] load failed: $e');
      debugPrintStack(stackTrace: st);
      errorMessage = e is TimeoutException
          ? 'Sambungan Firebase terlalu perlahan. Tekan Cuba Lagi.'
          : _message(e);
    } finally {
      isLoading = false;
      _notify();
    }
  }

  Future<bool> takePhoto() async {
    if (isBusy || currentItem == null) return false;
    isBusy = true;
    _notify();
    try {
      final permission = await Permission.camera.request();
      if (!permission.isGranted) {
        errorMessage = permission.isPermanentlyDenied
            ? 'Kebenaran kamera disekat. Buka Tetapan peranti.'
            : 'Kebenaran kamera diperlukan.';
        _notify();
        return false;
      }
      if (_disposed) return false;
      final image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 82,
        maxWidth: 1920,
        maxHeight: 1920,
      );
      if (image == null || _disposed) return false;
      previewImage = File(image.path);
      errorMessage = null;
      _notify();
      return true;
    } catch (e) {
      errorMessage = 'Kamera gagal: ${_message(e)}';
      _notify();
      return false;
    } finally {
      isBusy = false;
      _notify();
    }
  }

  void discardPreview() {
    if (isBusy) return;
    previewImage = null;
    _notify();
  }

  Future<bool> usePhoto() async {
    final item = currentItem, file = previewImage;
    if (item == null || file == null) return false;
    return _guarded(() async {
      final path = 'users/$participantId/treasure_hunt/${item.id}/latest.jpg';
      final ref = FirebaseStorage.instance.ref().child(path);
      final url = await ManagedUpload.send(
        ref,
        file: file,
        metadata: SettableMetadata(contentType: 'image/jpeg'),
        onProgress: (value) {
          uploadProgress = value;
          _notify();
        },
      );
      if (_disposed) return;
      final processed = item.copyWith(
        status: TreasureStatus.completed,
        imageUrl: url,
        storagePath: path,
        completionMethod: 'camera',
        completedAt: DateTime.now(),
      );
      await _persist(processed);
    });
  }

  Future<bool> skip() async {
    final item = currentItem;
    if (item == null) return false;
    return _guarded(() async {
      previewImage = null;
      await _persist(
        item.copyWith(
          status: TreasureStatus.skipped,
          completionMethod: 'skipped',
        ),
      );
    });
  }

  Future<void> _persist(TreasureItem item) async {
    final items = state.items.map((e) => e.id == item.id ? item : e).toList();
    final next = TreasureHuntState(
      items: items,
      completedAt: state.completedAt,
    );
    await _repository.process(
      state: next,
      item: item,
      studentName: participantName,
    );
    state = next;
  }

  Future<bool> finalize() => _guarded(() async {
    await _repository.finalize();
    state = await _repository.load(participantId);
  });
  Future<bool> _guarded(Future<void> Function() action) async {
    if (isBusy) return false;
    isBusy = true;
    errorMessage = null;
    uploadProgress = 0;
    _notify();
    try {
      await action();
      return true;
    } catch (e, st) {
      debugPrint('[TreasureHunt] save failed: $e');
      debugPrintStack(stackTrace: st);
      errorMessage = _message(e);
      return false;
    } finally {
      isBusy = false;
      uploadProgress = 0;
      _notify();
    }
  }

  String _message(Object e) => e
      .toString()
      .replaceFirst('Bad state: ', '')
      .replaceFirst('Exception: ', '');
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
