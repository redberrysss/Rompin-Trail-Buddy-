import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/sensory_activity_models.dart';
import 'group_service.dart';
import 'account_scope.dart';

class SensoryActivityRepository {
  SensoryActivityRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _accountScope = AccountScope(
        () => (auth ?? FirebaseAuth.instance).currentUser?.uid,
      ),
      _db = firestore ?? FirebaseFirestore.instance;
  final AccountScope _accountScope;
  final FirebaseFirestore _db;
  static const activityId = 'sensory_nature';
  static const activityTitle = 'Aktiviti Sensori Alam';
  String get _uid => _accountScope.userId;
  DocumentReference<Map<String, dynamic>> _session(String uid) => _db
      .collection('users')
      .doc(uid)
      .collection('activitySessions')
      .doc('${uid}_activity_2');

  Future<SensoryActivityState> loadOrStart(String participantId) async {
    final uid = _uid;
    if (participantId.trim() != uid) {
      throw StateError('ID pelajar tidak sepadan dengan pengguna semasa.');
    }
    final ref = _session(uid);
    final results = await Future.wait([
      ref.get(),
      ref.collection('stations').get(),
    ]);
    final parent = results[0] as DocumentSnapshot<Map<String, dynamic>>;
    final stationSnapshot = results[1] as QuerySnapshot<Map<String, dynamic>>;
    if (!parent.exists) {
      final batch = _db.batch();
      final initial = SensoryActivityState(
        stations: SensoryStationConfig.all
            .map(SensoryStationResponse.empty)
            .toList(),
      );
      batch.set(ref, _summary(uid, initial, started: true));
      for (final station in initial.stations) {
        batch.set(
          ref.collection('stations').doc(station.stationId),
          station.toMap(),
        );
      }
      await batch.commit();
      return initial;
    }
    return _stateFromSnapshots(uid, ref, parent, stationSnapshot);
  }

  Future<SensoryActivityState> load(String participantId) async {
    final uid = _uid;
    if (participantId.trim() != uid) {
      throw StateError('ID pelajar tidak sepadan dengan pengguna semasa.');
    }
    final ref = _session(uid);
    final results = await Future.wait([
      ref.get(),
      ref.collection('stations').get(),
    ]);
    return _stateFromSnapshots(
      uid,
      ref,
      results[0] as DocumentSnapshot<Map<String, dynamic>>,
      results[1] as QuerySnapshot<Map<String, dynamic>>,
    );
  }

  Future<SensoryActivityState> _stateFromSnapshots(
    String uid,
    DocumentReference<Map<String, dynamic>> ref,
    DocumentSnapshot<Map<String, dynamic>> parentSnapshot,
    QuerySnapshot<Map<String, dynamic>> stationSnapshot,
  ) async {
    final parent = parentSnapshot.data() ?? {};
    final docs = stationSnapshot.docs;
    final byId = {for (final d in docs) d.id: d.data()};
    final stations = SensoryStationConfig.all
        .map(
          (c) => byId[c.id] == null
              ? SensoryStationResponse.empty(c)
              : SensoryStationResponse.fromMap(c, byId[c.id]!),
        )
        .toList();
    final state = SensoryActivityState(
      stations: stations,
      completedAt: _date(parent['completedAt']),
    );
    if (parent['completedCount'] != state.completedCount ||
        parent['skippedCount'] != state.skippedCount ||
        parent['processedCount'] != state.processedCount) {
      unawaited(
        ref.set(_summary(uid, state), SetOptions(merge: true)).catchError((
          Object error,
          StackTrace stackTrace,
        ) {
          // The loaded item documents remain authoritative. A failed
          // background summary repair must not block opening the screen.
          return;
        }),
      );
    }
    return state;
  }

  Future<void> saveDraft(SensoryStationResponse response) async {
    final uid = _uid;
    if (response.status != SensoryStationStatus.pending) return;
    await _session(uid)
        .collection('stations')
        .doc(response.stationId)
        .set(response.toMap(), SetOptions(merge: true));
  }

  Future<void> process({
    required SensoryActivityState nextState,
    required SensoryStationResponse response,
    required String studentName,
  }) async {
    final uid = _uid;
    final session = _session(uid);
    final station = session.collection('stations').doc(response.stationId);
    final sensory = _db
        .collection('users')
        .doc(uid)
        .collection('sensoryRecords')
        .doc('${uid}_sensory_${response.stationId}');
    final discovery = _db
        .collection('users')
        .doc(uid)
        .collection('discoveries')
        .doc('${uid}_sensory_${response.stationId}');
    await _db.runTransaction((tx) async {
      final previous = await tx.get(station);
      if ((previous.data()?['status'] ?? 'pending') != 'pending') {
        throw StateError('Stesen ini telah diproses.');
      }
      tx.set(station, response.toMap(), SetOptions(merge: true));
      tx.set(session, _summary(uid, nextState), SetOptions(merge: true));
      tx.set(_db.collection('users').doc(uid), {
        'lastDataUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      if (response.status == SensoryStationStatus.completed) {
        final record = _legacyRecord(uid, response, studentName);
        tx.set(sensory, record, SetOptions(merge: true));
        if (response.imageUrl?.isNotEmpty ?? false) {
          tx.set(discovery, {
            ...record,
            'discoveryType': 'sensory',
          }, SetOptions(merge: true));
        }
      }
    });
    await _mirror(uid, nextState, response, studentName);
  }

  Future<void> finalize() async {
    final uid = _uid;
    final state = await load(uid);
    if (!state.isProcessed) {
      throw StateError('Masih terdapat stesen yang belum diproses.');
    }
    final ref = _session(uid);
    await _db.runTransaction((tx) async {
      final old = await tx.get(ref);
      tx.set(ref, {
        ..._summary(uid, state),
        'status': 'completed',
        'isCompleted': true,
        'progress': 1.0,
        'percentage': 100,
        if (old.data()?['completedAt'] == null)
          'completedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
    await _mirrorSession(uid, state);
  }

  Map<String, dynamic> _summary(
    String uid,
    SensoryActivityState s, {
    bool started = false,
  }) => {
    'id': '${uid}_activity_2',
    'ownerId': uid,
    'participantId': uid,
    'studentId': uid,
    'activityId': activityId,
    'activityTitle': activityTitle,
    'activityNumber': 2,
    'totalItems': 4,
    'completedCount': s.completedCount,
    'skippedCount': s.skippedCount,
    'processedCount': s.processedCount,
    'currentStationIndex': s.firstPendingIndex < 0 ? 4 : s.firstPendingIndex,
    'percentage': s.percentage,
    'progress': s.processedCount / 4,
    'status': s.isProcessed ? 'ready_to_complete' : 'in_progress',
    'isCompleted': false,
    'isSkipped': false,
    if (started) 'startedAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
    'createdAt': FieldValue.serverTimestamp(),
  };

  Map<String, dynamic> _legacyRecord(
    String uid,
    SensoryStationResponse r,
    String name,
  ) => {
    'id': '${uid}_sensory_${r.stationId}',
    'ownerId': uid,
    'participantId': uid,
    'studentId': uid,
    'studentName': name,
    'sessionId': '${uid}_activity_2',
    'activityId': activityId,
    'activityTitle': activityTitle,
    'activityNumber': 2,
    'stationId': r.stationId,
    'stationName': r.stationName,
    'stationNumber': r.order,
    'senseType': r.stationId,
    'selectedValue': r.selectedOptions.join(', '),
    'selectedOptions': r.selectedOptions,
    'selectedSecondaryOptions': r.selectedSecondaryOptions,
    'reaction': r.reaction,
    'emotion': r.feeling,
    'feeling': r.feeling,
    'textResponse': r.textResponse,
    'imageStoragePath': r.storagePath,
    'imageDownloadURL': r.imageUrl,
    'imageUrl': r.imageUrl,
    'audioStoragePath': r.audioStoragePath,
    'audioDownloadURL': r.audioUrl,
    'audioUrl': r.audioUrl,
    'audioDurationSeconds': r.audioDurationSeconds,
    'isSkipped': false,
    'createdAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
  };

  Future<String?> _groupCode(String uid) async {
    try {
      return await GroupService.instance.restoreGroupForUser(uid);
    } catch (_) {
      return null;
    }
  }

  Future<void> _mirror(
    String uid,
    SensoryActivityState s,
    SensoryStationResponse r,
    String name,
  ) async {
    final code = await _groupCode(uid);
    if (code == null) return;
    final batch = _db.batch();
    batch.set(
      _db
          .collection('groups')
          .doc(code)
          .collection('sessions')
          .doc('${uid}_activity_2'),
      _summary(uid, s),
      SetOptions(merge: true),
    );
    if (r.status == SensoryStationStatus.completed) {
      final record = _legacyRecord(uid, r, name);
      batch.set(
        _db
            .collection('groups')
            .doc(code)
            .collection('sensoryRecords')
            .doc('${uid}_sensory_${r.stationId}'),
        record,
        SetOptions(merge: true),
      );
      if (r.imageUrl?.isNotEmpty ?? false) {
        batch.set(
          _db
              .collection('groups')
              .doc(code)
              .collection('discoveries')
              .doc('${uid}_sensory_${r.stationId}'),
          {...record, 'discoveryType': 'sensory'},
          SetOptions(merge: true),
        );
      }
    }
    await batch.commit();
  }

  Future<void> _mirrorSession(String uid, SensoryActivityState s) async {
    final code = await _groupCode(uid);
    if (code != null) {
      final reference = _db
          .collection('groups')
          .doc(code)
          .collection('sessions')
          .doc('${uid}_activity_2');
      await _db.runTransaction((transaction) async {
        final existing = await transaction.get(reference);
        transaction.set(reference, {
          ..._summary(uid, s),
          'status': 'completed',
          'isCompleted': true,
          'progress': 1.0,
          'percentage': 100,
          if (existing.data()?['completedAt'] == null)
            'completedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      });
    }
  }

  DateTime? _date(dynamic v) => v is Timestamp
      ? v.toDate()
      : v is DateTime
      ? v
      : v is String
      ? DateTime.tryParse(v)
      : null;
}
