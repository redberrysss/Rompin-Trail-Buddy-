import 'dart:async';
import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import '../services/calm_sound_service.dart';
import '../services/managed_upload.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

import '../models/sensory_activity_models.dart';
import '../services/sensory_activity_repository.dart';

class SensoryActivityController extends ChangeNotifier {
  SensoryActivityController({
    required this.participantId,
    required this.participantName,
    SensoryActivityRepository? repository,
    AudioRecorder? audioRecorder,
    AudioPlayer? audioPlayer,
    Future<PermissionStatus> Function()? requestMicrophone,
  }) : _repository = repository ?? SensoryActivityRepository(),
       recorder = audioRecorder ?? AudioRecorder(),
       player = audioPlayer ?? AudioPlayer(),
       _requestMicrophone = requestMicrophone ?? Permission.microphone.request;
  final String participantId, participantName;
  final SensoryActivityRepository _repository;
  final ImagePicker _picker = ImagePicker();
  final AudioRecorder recorder;
  final AudioPlayer player;
  final Future<PermissionStatus> Function() _requestMicrophone;
  bool _audioOperation = false;
  bool get isAudioBusy => _audioOperation;
  SensoryActivityState state = SensoryActivityState(
    stations: SensoryStationConfig.all
        .map(SensoryStationResponse.empty)
        .toList(),
  );
  int stationIndex = 0;
  bool isLoading = true, isBusy = false, isRecording = false;
  double uploadProgress = 0;
  String? errorMessage;
  final Map<String, File> localPhotos = {};
  final Map<String, File> localAudio = {};
  Timer? _timer;
  int recordingSeconds = 0;
  bool _disposed = false;
  SensoryStationConfig get config => SensoryStationConfig.all[stationIndex];
  SensoryStationResponse get response => state.stations[stationIndex];

  Future<void> initialize() async {
    isLoading = true;
    errorMessage = null;
    _notify();
    try {
      state = await _repository
          .loadOrStart(participantId)
          .timeout(const Duration(seconds: 12));
      stationIndex = state.firstPendingIndex < 0 ? 3 : state.firstPendingIndex;
    } catch (e, st) {
      debugPrint('[Sensory] load failed: $e');
      debugPrintStack(stackTrace: st);
      errorMessage = e is TimeoutException
          ? 'Sambungan Firebase terlalu perlahan. Tekan Cuba Lagi.'
          : _message(e);
    } finally {
      isLoading = false;
      _notify();
    }
  }

  void openStation(int index) {
    if (isBusy || isRecording || _audioOperation || index < 0 || index > 3) {
      return;
    }
    stationIndex = index;
    errorMessage = null;
    _notify();
  }

  void _replace(SensoryStationResponse value) {
    if (isBusy || _disposed) return;
    final list = [...state.stations];
    list[stationIndex] = value;
    state = SensoryActivityState(
      stations: list,
      completedAt: state.completedAt,
    );
    _notify();
  }

  void togglePrimary(String v) {
    final values = [...response.selectedOptions];
    values.contains(v) ? values.remove(v) : values.add(v);
    _replace(response.copyWith(selectedOptions: values));
  }

  void toggleSecondary(String v) {
    final values = [...response.selectedSecondaryOptions];
    values.contains(v) ? values.remove(v) : values.add(v);
    _replace(response.copyWith(selectedSecondaryOptions: values));
  }

  void setFeeling(String v) => _replace(response.copyWith(feeling: v));
  void setReaction(String v) => _replace(response.copyWith(reaction: v));
  void setText(String v) => _replace(response.copyWith(textResponse: v));
  Future<bool> saveDraft() async {
    if (isBusy || _audioOperation || _disposed) return false;
    isBusy = true;
    _notify();
    try {
      if (isRecording && !await stopRecording()) return false;
      await _repository
          .saveDraft(response)
          .timeout(const Duration(seconds: 15));
      errorMessage = null;
      return true;
    } catch (_) {
      errorMessage =
          'Draf belum dapat disimpan. Semak sambungan dan cuba lagi.';
      return false;
    } finally {
      isBusy = false;
      _notify();
    }
  }

  Future<void> takePhoto() async {
    if (isBusy) return;
    isBusy = true;
    _notify();
    try {
      final p = await Permission.camera.request();
      if (!p.isGranted) {
        errorMessage = p.isPermanentlyDenied
            ? 'Kebenaran kamera disekat. Buka Tetapan peranti.'
            : 'Kebenaran kamera diperlukan.';
        _notify();
        return;
      }
      if (_disposed) return;
      final x = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 82,
        maxWidth: 1920,
        maxHeight: 1920,
      );
      if (x != null && !_disposed) {
        localPhotos[config.id] = File(x.path);
        _notify();
      }
    } catch (e) {
      errorMessage = 'Kamera gagal: ${_message(e)}';
      _notify();
    } finally {
      isBusy = false;
      _notify();
    }
  }

  void removePhoto() {
    if (isBusy || _disposed) return;
    localPhotos.remove(config.id);
    _replace(response.copyWith(clearImage: true));
  }

  Future<void> toggleRecording() async {
    unawaited(CalmSoundService.instance.stop());
    if (_audioOperation || isBusy || _disposed) return;
    if (isRecording) {
      await stopRecording();
      return;
    }
    _audioOperation = true;
    errorMessage = null;
    _notify();
    try {
      final permission = await _requestMicrophone();
      if (_disposed) return;
      if (!permission.isGranted || !await recorder.hasPermission()) {
        errorMessage = permission.isPermanentlyDenied
            ? 'Kebenaran mikrofon disekat. Buka Tetapan peranti.'
            : 'Kebenaran mikrofon diperlukan untuk merakam.';
        return;
      }
      final dir = await getTemporaryDirectory();
      if (_disposed) return;
      final path = '${dir.path}/sensory_${participantId}_hearing.m4a';
      await recorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc),
        path: path,
      );
      if (_disposed) {
        await recorder.stop();
        return;
      }
      isRecording = true;
      recordingSeconds = 0;
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        recordingSeconds++;
        _notify();
      });
    } catch (_) {
      errorMessage =
          'Rakaman tidak dapat dimulakan. Semak kebenaran mikrofon dan cuba lagi.';
    } finally {
      _audioOperation = false;
      _notify();
    }
  }

  Future<bool> stopRecording() async {
    if (_audioOperation) return false;
    if (!isRecording) return true;
    _audioOperation = true;
    _notify();
    try {
      final path = await recorder.stop();
      if (path != null && !_disposed) localAudio['hearing'] = File(path);
      isRecording = false;
      _timer?.cancel();
      return true;
    } catch (_) {
      errorMessage =
          'Rakaman gagal dihentikan. Cuba hentikan rakaman semula sebelum menyimpan.';
      return false;
    } finally {
      _audioOperation = false;
      _notify();
    }
  }

  Future<void> playRecording() async {
    unawaited(CalmSoundService.instance.stop());
    if (isBusy || isRecording || _audioOperation || _disposed) return;
    final file = localAudio['hearing'];
    final url = response.audioUrl;
    try {
      if (player.playing) {
        await player.pause();
      } else {
        if (file != null) {
          await player.setFilePath(file.path);
        } else if (url?.isNotEmpty == true) {
          await player.setUrl(url!);
        } else {
          return;
        }
        unawaited(
          player.play().then((_) => _notify()).catchError((Object error) {
            errorMessage = 'Audio tidak dapat dimainkan. Cuba lagi.';
            _notify();
          }),
        );
      }
      _notify();
    } catch (e) {
      errorMessage = 'Audio tidak dapat dimainkan: ${_message(e)}';
      _notify();
    }
  }

  Future<void> deleteRecording() async {
    if (isBusy || isRecording || _audioOperation || _disposed) return;
    _audioOperation = true;
    _notify();
    try {
      await player.stop();
      localAudio.remove('hearing');
      recordingSeconds = 0;
      _replace(response.copyWith(clearAudio: true));
    } catch (_) {
      errorMessage = 'Audio tidak dapat dihentikan. Cuba lagi.';
    } finally {
      _audioOperation = false;
      _notify();
    }
  }

  String? validate() {
    if (response.selectedOptions.isEmpty) {
      return 'Sila pilih sekurang-kurangnya satu jawapan.';
    }
    if (config.secondaryOptions.isNotEmpty &&
        response.selectedSecondaryOptions.isEmpty) {
      return 'Sila lengkapkan pilihan kedua.';
    }
    if (config.id == 'smelling' && (response.reaction ?? '').isEmpty) {
      return 'Sila pilih reaksi anda.';
    }
    if ((response.feeling ?? '').isEmpty) return 'Sila pilih perasaan anda.';
    return null;
  }

  Future<bool> submit() async {
    final validation = validate();
    if (validation != null) {
      errorMessage = validation;
      _notify();
      return false;
    }
    return _guarded(() async {
      var next = response;
      final photo = localPhotos[config.id];
      if (photo != null) {
        final path =
            'users/$participantId/sensory_activity/${config.id}/photo.jpg';
        final url = await _upload(path, photo, 'image/jpeg');
        next = next.copyWith(imageUrl: url, storagePath: path);
      }
      final audio = localAudio[config.id];
      if (audio != null) {
        final path =
            'users/$participantId/sensory_activity/${config.id}/audio.m4a';
        final url = await _upload(path, audio, 'audio/mp4');
        next = next.copyWith(
          audioUrl: url,
          audioStoragePath: path,
          audioDurationSeconds: recordingSeconds,
        );
      }
      next = next.copyWith(
        status: SensoryStationStatus.completed,
        completionMethod: 'response',
        completedAt: DateTime.now(),
      );
      await _persist(next);
    });
  }

  Future<bool> skip() => _guarded(() async {
    await _persist(
      response.copyWith(
        status: SensoryStationStatus.skipped,
        completionMethod: 'skipped',
      ),
    );
  });
  Future<void> _persist(SensoryStationResponse value) async {
    final items = [...state.stations];
    items[stationIndex] = value;
    final next = SensoryActivityState(
      stations: items,
      completedAt: state.completedAt,
    );
    await _repository.process(
      nextState: next,
      response: value,
      studentName: participantName,
    );
    state = next;
    final pending = state.firstPendingIndex;
    if (pending >= 0) stationIndex = pending;
  }

  Future<String> _upload(String path, File file, String type) async {
    final ref = FirebaseStorage.instance.ref().child(path);
    return ManagedUpload.send(
      ref,
      file: file,
      metadata: SettableMetadata(contentType: type),
      onProgress: (value) {
        uploadProgress = value;
        _notify();
      },
    );
  }

  Future<bool> skipAll() => _guarded(() async {
    while (state.firstPendingIndex >= 0) {
      stationIndex = state.firstPendingIndex;
      await _persist(
        response.copyWith(
          status: SensoryStationStatus.skipped,
          completionMethod: 'skipped',
        ),
      );
    }
  });
  Future<bool> finalize() => _guarded(() async {
    await _repository.finalize();
    state = await _repository.load(participantId);
  });
  Future<bool> _guarded(Future<void> Function() action) async {
    if (isBusy || _audioOperation || _disposed) return false;
    isBusy = true;
    errorMessage = null;
    uploadProgress = 0;
    _notify();
    try {
      if (isRecording && !await stopRecording()) return false;
      if (_disposed) return false;
      await action();
      return !_disposed;
    } catch (e, st) {
      debugPrint('[Sensory] save failed: $e');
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
    _timer?.cancel();
    unawaited(recorder.dispose().catchError((Object error) {}));
    unawaited(player.dispose().catchError((Object error) {}));
    super.dispose();
  }
}
