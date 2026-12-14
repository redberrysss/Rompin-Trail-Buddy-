import 'dart:async';
import 'package:just_audio/just_audio.dart';
import 'package:record/record.dart';
import 'package:rompin_forest_explorer/models/nature_walk_state.dart';
import 'package:rompin_forest_explorer/models/sensory_activity_models.dart';
import 'package:rompin_forest_explorer/models/treasure_hunt_state.dart';
import 'package:rompin_forest_explorer/services/nature_walk_repository.dart';
import 'package:rompin_forest_explorer/services/treasure_hunt_repository.dart';
import 'package:rompin_forest_explorer/services/sensory_activity_repository.dart';
import 'package:rompin_forest_explorer/services/nature_art_repository.dart';

class MemoryWalk implements NatureWalkRepository {
  NatureWalkState state = const NatureWalkState(items: NatureWalkItem.defaults);
  Completer<void>? gate;
  int saves = 0;
  @override
  Future<NatureWalkState> loadOrStart(String id) async => state;
  @override
  Future<NatureWalkState> load(String id) async => state;
  @override
  Future<void> saveProcessedItem({
    required NatureWalkState state,
    required NatureWalkItem item,
    required String participantName,
  }) async {
    saves++;
    await gate?.future;
    this.state = state;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MemoryTreasure implements TreasureHuntRepository {
  TreasureHuntState state = const TreasureHuntState(
    items: TreasureItem.defaults,
  );
  @override
  Future<TreasureHuntState> loadOrStart(String id) async => state;
  @override
  Future<TreasureHuntState> load(String id) async => state;
  @override
  Future<void> process({
    required TreasureHuntState state,
    required TreasureItem item,
    required String studentName,
  }) async {
    this.state = state;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MemorySensory implements SensoryActivityRepository {
  SensoryActivityState state = SensoryActivityState(
    stations: SensoryStationConfig.all
        .map(SensoryStationResponse.empty)
        .toList(),
  );
  Completer<void>? gate;
  int saves = 0;
  @override
  Future<SensoryActivityState> loadOrStart(String id) async => state;
  @override
  Future<SensoryActivityState> load(String id) async => state;
  @override
  Future<void> process({
    required SensoryActivityState nextState,
    required SensoryStationResponse response,
    required String studentName,
  }) async {
    saves++;
    await gate?.future;
    state = nextState;
  }

  @override
  Future<void> saveDraft(SensoryStationResponse response) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MemoryArt implements NatureArtRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class QuietRecorder implements AudioRecorder {
  int stops = 0;
  bool failStop = false;
  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #stop) {
      stops++;
      return failStop
          ? Future<String?>.error(StateError('stop failed'))
          : Future<String?>.value(null);
    }
    if (invocation.memberName == #hasPermission) {
      return Future<bool>.value(true);
    }
    if ([#dispose, #start, #cancel].contains(invocation.memberName)) {
      return Future<void>.value();
    }
    return super.noSuchMethod(invocation);
  }
}

class QuietPlayer implements AudioPlayer {
  bool active = false;
  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #playing) return active;
    if (invocation.memberName == #setFilePath ||
        invocation.memberName == #setUrl) {
      return Future<Duration?>.value(Duration.zero);
    }
    if ([#dispose, #stop, #pause, #play].contains(invocation.memberName)) {
      active = invocation.memberName == #play;
      return Future<void>.value();
    }
    return super.noSuchMethod(invocation);
  }
}
