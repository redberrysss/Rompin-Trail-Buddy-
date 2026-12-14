import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:rompin_forest_explorer/models/nature_art_models.dart';
import 'package:rompin_forest_explorer/models/sensory_activity_models.dart';
import 'package:rompin_forest_explorer/viewmodels/nature_art_controller.dart';
import 'package:rompin_forest_explorer/viewmodels/nature_walk_controller.dart';
import 'package:rompin_forest_explorer/viewmodels/sensory_activity_controller.dart';
import 'support/activity_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  NatureArtController art() => NatureArtController(
    participantId: 'test',
    participantName: 'Peserta',
    repository: MemoryArt(),
  );
  SensoryActivityController sensory(
    MemorySensory repo,
    QuietRecorder recorder,
  ) => SensoryActivityController(
    participantId: 'test',
    participantName: 'Peserta',
    repository: repo,
    audioRecorder: recorder,
    audioPlayer: QuietPlayer(),
  );
  test(
    'failed draft save keeps the station open with a retry message',
    () async {
      final c = sensory(FailingDraft(), QuietRecorder());
      addTearDown(c.dispose);
      await c.initialize();
      final original = c.stationIndex;
      if (await c.saveDraft()) c.openStation(original + 1);
      expect(c.stationIndex, original);
      expect(c.errorMessage, contains('Draf'));
      expect(c.isBusy, isFalse);
    },
  );
  test('editing another artwork cannot undo a previous artwork', () {
    final c = art();
    addTearDown(c.dispose);
    c.addSticker('star');
    c.setTitle('Old');
    c.edit(
      const NatureArtwork(
        id: 'different',
        title: 'Saved',
        mode: 'digital',
        background: 'white',
        elements: [],
      ),
    );
    expect(c.canUndo, isFalse);
    c.undo();
    expect(c.title, 'Saved');
    expect(c.elements, isEmpty);
    expect(c.dirty, isFalse);
  });
  test('bringing an element forward is dirty and can be undone', () {
    final c = art();
    addTearDown(c.dispose);
    c.addSticker('star');
    c.addSticker('sun');
    final original = [...c.elements];
    c.dirty = false;
    c.select(original.first.id);
    expect(c.elements.last.id, original.first.id);
    expect(c.dirty, isTrue);
    c.undo();
    expect(c.elements.first.id, original.first.id);
  });
  test('canvas mutations are blocked during export or save', () {
    final c = art();
    addTearDown(c.dispose);
    c.setTitle('Keep');
    c.addSticker('star');
    c.setCapturing(true);
    c.reset();
    c.setTitle('Changed');
    c.addSticker('sun');
    c.undo();
    expect(c.title, 'Keep');
    expect(c.elements.length, 1);
    c.setCapturing(false);
    c.saving = true;
    c.newDigital();
    expect(c.title, 'Keep');
    expect(c.elements.length, 1);
  });
  test(
    'nature walk prevents double submission until persistence completes',
    () async {
      final repo = MemoryWalk()..gate = Completer<void>();
      final c = NatureWalkController(
        participantId: 'test',
        participantName: 'Peserta',
        repository: repo,
      );
      addTearDown(c.dispose);
      await c.initialize();
      final save = c.completeManually();
      expect(await c.skipCurrent(), isFalse);
      expect(repo.saves, 1);
      repo.gate!.complete();
      expect(await save, isTrue);
      expect(c.state.processedCount, 1);
    },
  );
  test(
    'sensory save stops recording and rejects station/answer changes while saving',
    () async {
      final repo = MemorySensory()..gate = Completer<void>();
      final recorder = QuietRecorder();
      final c = sensory(repo, recorder);
      addTearDown(c.dispose);
      c.openStation(1);
      c.togglePrimary('Burung');
      c.setFeeling('Tenang');
      c.isRecording = true;
      final save = c.submit();
      await Future<void>.delayed(Duration.zero);
      expect(recorder.stops, 1);
      expect(c.isRecording, isFalse);
      c.openStation(3);
      c.togglePrimary('Air');
      c.setFeeling('Changed');
      expect(c.stationIndex, 1);
      expect(c.response.selectedOptions, ['Burung']);
      expect(c.response.feeling, 'Tenang');
      repo.gate!.complete();
      expect(await save, isTrue);
      expect(repo.saves, 1);
    },
  );
  test('recording stop failure does not persist or silently advance', () async {
    final repo = MemorySensory();
    final recorder = QuietRecorder()..failStop = true;
    final c = sensory(repo, recorder);
    addTearDown(c.dispose);
    c.openStation(1);
    c.togglePrimary('Burung');
    c.setFeeling('Tenang');
    c.isRecording = true;
    expect(await c.submit(), isFalse);
    expect(repo.saves, 0);
    expect(c.stationIndex, 1);
    expect(c.errorMessage, isNotNull);
  });
  test(
    'permission requests cannot start duplicate recording operations',
    () async {
      final pending = Completer<PermissionStatus>();
      var requests = 0;
      final c = SensoryActivityController(
        participantId: 'test',
        participantName: 'Peserta',
        repository: MemorySensory(),
        audioRecorder: QuietRecorder(),
        audioPlayer: QuietPlayer(),
        requestMicrophone: () {
          requests++;
          return pending.future;
        },
      );
      addTearDown(c.dispose);
      final start = c.toggleRecording();
      await c.toggleRecording();
      expect(requests, 1);
      pending.complete(PermissionStatus.denied);
      await start;
      expect(c.isRecording, isFalse);
      expect(c.isAudioBusy, isFalse);
      expect(c.errorMessage, contains('mikrofon'));
    },
  );
  test(
    'explicit media removal clears stored metadata while preserving answers',
    () {
      final response =
          SensoryStationResponse.empty(SensoryStationConfig.all.first).copyWith(
            selectedOptions: ['Hijau'],
            feeling: 'Tenang',
            imageUrl: 'https://example.test/photo.jpg',
            storagePath: 'photo',
            audioUrl: 'audio',
            audioStoragePath: 'path',
            audioDurationSeconds: 10,
          );
      final cleared = response.copyWith(clearImage: true, clearAudio: true);
      expect(cleared.imageUrl, isNull);
      expect(cleared.audioUrl, isNull);
      expect(cleared.storagePath, isNull);
      expect(cleared.audioDurationSeconds, isNull);
      expect(cleared.selectedOptions, ['Hijau']);
      expect(cleared.feeling, 'Tenang');
    },
  );
}

class FailingDraft extends MemorySensory {
  @override
  Future<void> saveDraft(SensoryStationResponse response) async {
    throw StateError('offline');
  }
}
