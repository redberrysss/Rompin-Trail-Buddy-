import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../services/managed_upload.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:uuid/uuid.dart';
import '../models/nature_art_models.dart';
import '../models/student_discovery.dart';
import '../services/activity_data_service.dart';
import '../services/nature_art_repository.dart';

class NatureArtController extends ChangeNotifier {
  NatureArtController({
    required this.participantId,
    required this.participantName,
    NatureArtRepository? repository,
  }) : _repository = repository ?? NatureArtRepository();
  final String participantId, participantName;
  final NatureArtRepository _repository;
  final ImagePicker _picker = ImagePicker();
  List<ArtGalleryImage> gallery = [];
  List<NatureArtwork> savedArtworks = [];
  List<ArtCanvasElement> elements = [];
  String background = 'white', title = '';
  String? editingId, selectedId, errorMessage;
  File? physicalPhoto;
  bool loading = true, saving = false, capturing = false, dirty = false;
  double uploadProgress = 0;
  final List<ArtEditorSnapshot> _history = [];
  final List<StreamSubscription> _subscriptions = [];
  Timer? _reloadTimer;
  bool _disposed = false;
  bool takingPhoto = false;
  bool get canUndo => _history.isNotEmpty;
  int get selectedImages =>
      elements.where((e) => e.type == CanvasElementType.discoveryImage).length;
  Future<void> initialize() async {
    loading = true;
    _notify();
    await _reload();
    if (_disposed) return;
    for (final collection in [
      'observations',
      'sensoryRecords',
      'treasureRecords',
      'artworks',
      'discoveries',
    ]) {
      _subscriptions.add(
        FirebaseFirestore.instance
            .collection('users')
            .doc(participantId)
            .collection(collection)
            .snapshots()
            .listen(
              (_) {
                _reloadTimer?.cancel();
                _reloadTimer = Timer(
                  const Duration(milliseconds: 350),
                  _reload,
                );
              },
              onError: (Object error) {
                errorMessage =
                    'Kemas kini galeri terhenti. Buka semula aktiviti untuk mencuba lagi.';
                _notify();
              },
            ),
      );
    }
    loading = false;
    _notify();
  }

  Future<void> _reload() async {
    try {
      final results = await Future.wait([
        ActivityDataService.instance.loadStudentDiscoveries(participantId),
        _repository.loadArtworks(participantId),
      ]);
      final discoveries = (results[0] as StudentDiscoveryResult).items;
      final seen = <String>{};
      gallery = discoveries
          .where(
            (d) =>
                d.imageUrl != null &&
                d.imageUrl!.isNotEmpty &&
                d.id != editingId &&
                seen.add(d.imageUrl!),
          )
          .map<ArtGalleryImage>(
            (d) => ArtGalleryImage(
              id: d.id,
              url: d.imageUrl!,
              label: d.title,
              source: 'A${_activityNumber(d.subtitle)}',
            ),
          )
          .toList();
      savedArtworks = results[1] as List<NatureArtwork>;
      errorMessage = null;
    } catch (e, st) {
      debugPrint('[NatureArt] reload failed: $e');
      debugPrintStack(stackTrace: st);
      errorMessage = e.toString();
    } finally {
      _notify();
    }
  }

  int _activityNumber(String subtitle) => subtitle.contains('Jelajah')
      ? 1
      : subtitle.contains('Sensori')
      ? 2
      : subtitle.contains('Treasure')
      ? 3
      : 4;
  void _remember() {
    _history.add(ArtEditorSnapshot([...elements], background, title));
    if (_history.length > 30) _history.removeAt(0);
  }

  void addImage(ArtGalleryImage image) {
    if (saving || capturing) return;
    final existing = elements.indexWhere(
      (e) => e.sourceDiscoveryId == image.id,
    );
    _remember();
    if (existing >= 0) {
      elements.removeAt(existing);
    } else {
      final id = const Uuid().v4();
      elements.add(
        ArtCanvasElement(
          id: id,
          type: CanvasElementType.discoveryImage,
          sourceDiscoveryId: image.id,
          sourceUrl: image.url,
          position: const Offset(110, 110),
          zIndex: elements.length,
        ),
      );
      selectedId = id;
    }
    dirty = true;
    _notify();
  }

  void addSticker(String value) {
    if (saving || capturing) return;
    _remember();
    final id = const Uuid().v4();
    elements.add(
      ArtCanvasElement(
        id: id,
        type: CanvasElementType.sticker,
        stickerValue: value,
        position: const Offset(140, 120),
        zIndex: elements.length,
      ),
    );
    selectedId = id;
    dirty = true;
    _notify();
  }

  void select(String id) {
    if (saving || capturing) return;
    selectedId = id;
    final index = elements.indexWhere((e) => e.id == id);
    if (index >= 0 && index != elements.length - 1) {
      _remember();
      dirty = true;
      final item = elements.removeAt(index);
      elements.add(item.copyWith(zIndex: elements.length));
    }
    _notify();
  }

  void beginTransform() {
    if (saving || capturing) return;
    _remember();
  }

  void transform(
    String id, {
    required Offset position,
    required double scale,
    required double rotation,
  }) {
    if (saving || capturing) return;
    final i = elements.indexWhere((e) => e.id == id);
    if (i < 0) return;
    elements[i] = elements[i].copyWith(
      position: Offset(
        position.dx.clamp(-60, 500),
        position.dy.clamp(-60, 500),
      ),
      scale: scale.clamp(.4, 3),
      rotation: rotation,
    );
    dirty = true;
    _notify();
  }

  void deleteSelected() {
    if (saving || capturing) return;
    final i = elements.indexWhere((e) => e.id == selectedId);
    if (i < 0) return;
    _remember();
    elements.removeAt(i);
    selectedId = null;
    dirty = true;
    _notify();
  }

  void setBackground(String value) {
    if (saving || capturing) return;
    if (background == value) return;
    _remember();
    background = value;
    dirty = true;
    _notify();
  }

  void setTitle(String value) {
    if (saving || capturing) return;
    title = value;
    dirty = true;
    _notify();
  }

  void setError(String value) {
    errorMessage = value;
    _notify();
  }

  void undo() {
    if (saving || capturing) return;
    if (_history.isEmpty) return;
    final s = _history.removeLast();
    elements = [...s.elements];
    background = s.background;
    title = s.title;
    dirty = true;
    selectedId = null;
    _notify();
  }

  void reset() {
    if (saving || capturing) return;
    _remember();
    elements = [];
    background = 'white';
    title = '';
    selectedId = null;
    dirty = true;
    _notify();
  }

  void setCapturing(bool value) {
    capturing = value;
    if (value) selectedId = null;
    _notify();
  }

  void edit(NatureArtwork art) {
    if (saving || capturing) return;
    _history.clear();
    errorMessage = null;
    editingId = art.id;
    title = art.title;
    background = art.background;
    elements = [...art.elements];
    dirty = false;
    selectedId = null;
    _notify();
  }

  void newDigital() {
    if (saving || capturing) return;
    errorMessage = null;
    physicalPhoto = null;
    editingId = null;
    title = '';
    background = 'white';
    elements = [];
    selectedId = null;
    dirty = false;
    _history.clear();
    _notify();
  }

  Future<void> takePhysicalPhoto() async {
    if (saving || takingPhoto) return;
    takingPhoto = true;
    errorMessage = null;
    _notify();
    try {
      final permission = await Permission.camera.request();
      if (_disposed) return;
      if (!permission.isGranted) {
        errorMessage = permission.isPermanentlyDenied
            ? 'Kebenaran kamera disekat. Buka Tetapan peranti.'
            : 'Kebenaran kamera diperlukan.';
        return;
      }
      final image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 82,
        maxWidth: 1920,
        maxHeight: 1920,
      );
      if (image != null && !_disposed) {
        physicalPhoto = File(image.path);
        dirty = true;
      }
    } catch (_) {
      errorMessage =
          'Kamera tidak dapat dibuka. Semak kebenaran dan cuba lagi.';
    } finally {
      takingPhoto = false;
      _notify();
    }
  }

  void clearPhysical() {
    if (saving || capturing) return;
    physicalPhoto = null;
    _notify();
  }

  String? validateDigital() {
    if (title.trim().isEmpty) return 'Tajuk karya diperlukan.';
    if (elements.isEmpty) {
      return 'Tambah sekurang-kurangnya satu gambar atau stiker.';
    }
    return null;
  }

  Future<bool> saveDigital(Uint8List bytes) async {
    final validation = validateDigital();
    if (validation != null) {
      errorMessage = validation;
      _notify();
      return false;
    }
    return _save(mode: 'digital', bytes: bytes);
  }

  Future<bool> savePhysical() async {
    if (title.trim().isEmpty) {
      errorMessage = 'Tajuk karya diperlukan.';
      _notify();
      return false;
    }
    if (physicalPhoto == null) {
      errorMessage = 'Ambil gambar hasil kraf dahulu.';
      _notify();
      return false;
    }
    return _save(mode: 'physical', file: physicalPhoto);
  }

  Future<bool> _save({
    required String mode,
    Uint8List? bytes,
    File? file,
  }) async {
    if (saving) return false;
    final savedTitle = title.trim();
    final savedBackground = background;
    final savedElements = [...elements];
    saving = true;
    uploadProgress = 0;
    errorMessage = null;
    _notify();
    try {
      final id = editingId ?? const Uuid().v4();
      final path =
          'users/$participantId/artworks/$id/artwork.${mode == 'digital' ? 'png' : 'jpg'}';
      final ref = FirebaseStorage.instance.ref().child(path);
      final url = await ManagedUpload.send(
        ref,
        bytes: bytes,
        file: file,
        metadata: SettableMetadata(
          contentType: bytes != null ? 'image/png' : 'image/jpeg',
        ),
        onProgress: (value) {
          uploadProgress = value;
          _notify();
        },
      );
      if (_disposed) return false;
      await _repository.saveArtwork(
        artwork: NatureArtwork(
          id: id,
          title: savedTitle,
          mode: mode,
          background: savedBackground,
          elements: mode == 'digital' ? savedElements : const [],
          imageUrl: url,
          storagePath: path,
        ),
        studentName: participantName,
      );
      editingId = id;
      dirty = false;
      await _reload();
      return true;
    } catch (e, st) {
      debugPrint('[NatureArt] save failed: $e');
      debugPrintStack(stackTrace: st);
      errorMessage = e.toString();
      return false;
    } finally {
      saving = false;
      uploadProgress = 0;
      _notify();
    }
  }

  Color get backgroundColor => switch (background) {
    'leaf_green' => const Color(0xFFDDF4D5),
    'sky_blue' => const Color(0xFFDDEFFF),
    'earth_brown' => const Color(0xFFF1DFC3),
    _ => Colors.white,
  };
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _reloadTimer?.cancel();
    for (final s in _subscriptions) {
      s.cancel();
    }
    super.dispose();
  }
}
