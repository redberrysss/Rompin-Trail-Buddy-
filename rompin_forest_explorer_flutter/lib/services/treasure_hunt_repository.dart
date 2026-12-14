import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/treasure_hunt_state.dart';
import 'group_service.dart';
import 'account_scope.dart';

class TreasureHuntRepository {
  TreasureHuntRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _accountScope = AccountScope(
        () => (auth ?? FirebaseAuth.instance).currentUser?.uid,
      ),
      _db = firestore ?? FirebaseFirestore.instance;
  final AccountScope _accountScope;
  final FirebaseFirestore _db;
  static const activityId = 'nature_treasure_hunt',
      activityTitle = 'Nature Treasure Hunt';
  String get _uid => _accountScope.userId;
  DocumentReference<Map<String, dynamic>> _session(String uid) => _db
      .collection('users')
      .doc(uid)
      .collection('activitySessions')
      .doc('${uid}_activity_3');
  Future<TreasureHuntState> loadOrStart(String participantId) async {
    final uid = _uid;
    if (participantId.trim() != uid) {
      throw StateError('ID pelajar tidak sepadan dengan pengguna semasa.');
    }
    final ref = _session(uid);
    final result = await Future.wait([
      ref.get(),
      ref.collection('items').get(),
    ]);
    final parent = result[0] as DocumentSnapshot<Map<String, dynamic>>;
    final itemSnapshot = result[1] as QuerySnapshot<Map<String, dynamic>>;
    if (!parent.exists) {
      final state = const TreasureHuntState(items: TreasureItem.defaults);
      final batch = _db.batch();
      batch.set(ref, _summary(uid, state, started: true));
      for (final item in state.items) {
        batch.set(ref.collection('items').doc(item.id), item.toMap());
      }
      await batch.commit();
      return state;
    }
    return _stateFromSnapshots(uid, ref, parent, itemSnapshot);
  }

  Future<TreasureHuntState> load(String participantId) async {
    final uid = _uid;
    if (participantId.trim() != uid) {
      throw StateError('ID pelajar tidak sepadan dengan pengguna semasa.');
    }
    final ref = _session(uid);
    final result = await Future.wait([
      ref.get(),
      ref.collection('items').get(),
    ]);
    return _stateFromSnapshots(
      uid,
      ref,
      result[0] as DocumentSnapshot<Map<String, dynamic>>,
      result[1] as QuerySnapshot<Map<String, dynamic>>,
    );
  }

  Future<TreasureHuntState> _stateFromSnapshots(
    String uid,
    DocumentReference<Map<String, dynamic>> ref,
    DocumentSnapshot<Map<String, dynamic>> parentSnapshot,
    QuerySnapshot<Map<String, dynamic>> itemSnapshot,
  ) async {
    final parent = parentSnapshot.data() ?? {};
    final docs = itemSnapshot.docs;
    final byId = {for (final d in docs) d.id: d.data()};
    final items = TreasureItem.defaults
        .map(
          (d) => byId[d.id] == null ? d : TreasureItem.fromMap(d, byId[d.id]!),
        )
        .toList();
    final state = TreasureHuntState(
      items: items,
      completedAt: _date(parent['completedAt']),
    );
    if (parent['processedCount'] != state.processedCount ||
        parent['completedCount'] != state.completedCount ||
        parent['skippedCount'] != state.skippedCount) {
      unawaited(
        ref
            .set(_summary(uid, state), SetOptions(merge: true))
            .catchError((Object error, StackTrace stackTrace) {}),
      );
    }
    return state;
  }

  Future<void> process({
    required TreasureHuntState state,
    required TreasureItem item,
    required String studentName,
  }) async {
    final uid = _uid, session = _session(_uid);
    final itemRef = session.collection('items').doc(item.id);
    final record = _db
        .collection('users')
        .doc(uid)
        .collection('treasureRecords')
        .doc('${uid}_treasure_${item.id}');
    final discovery = _db
        .collection('users')
        .doc(uid)
        .collection('discoveries')
        .doc('${uid}_treasure_${item.id}');
    await _db.runTransaction((tx) async {
      final existing = await tx.get(itemRef);
      if ((existing.data()?['status'] ?? 'pending') != 'pending') {
        throw StateError('${item.name} telah diproses.');
      }
      tx.set(itemRef, item.toMap(), SetOptions(merge: true));
      tx.set(session, _summary(uid, state), SetOptions(merge: true));
      tx.set(_db.collection('users').doc(uid), {
        'lastDataUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      if (item.status == TreasureStatus.completed) {
        final data = _record(uid, item, studentName);
        tx.set(record, data, SetOptions(merge: true));
        if (item.imageUrl?.isNotEmpty ?? false) {
          tx.set(discovery, {
            ...data,
            'discoveryType': 'treasure',
          }, SetOptions(merge: true));
        }
      }
    });
    await _mirror(uid, state, item, studentName);
  }

  Future<void> finalize() async {
    final uid = _uid, state = await load(_uid);
    if (!state.isProcessed) {
      throw StateError('Masih terdapat item yang belum diproses.');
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
    await _mirrorFinal(uid, state);
  }

  Map<String, dynamic> _summary(
    String uid,
    TreasureHuntState s, {
    bool started = false,
  }) => {
    'id': '${uid}_activity_3',
    'ownerId': uid,
    'participantId': uid,
    'studentId': uid,
    'activityId': activityId,
    'activityTitle': activityTitle,
    'activityNumber': 3,
    'totalItems': 5,
    'completedCount': s.completedCount,
    'skippedCount': s.skippedCount,
    'processedCount': s.processedCount,
    'percentage': s.percentage,
    'progress': s.processedCount / 5,
    'status': s.isProcessed ? 'ready_to_complete' : 'in_progress',
    'isCompleted': false,
    'isSkipped': false,
    if (started) 'startedAt': FieldValue.serverTimestamp(),
    'createdAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
  };
  Map<String, dynamic> _record(String uid, TreasureItem i, String name) => {
    'id': '${uid}_treasure_${i.id}',
    'ownerId': uid,
    'participantId': uid,
    'studentId': uid,
    'studentName': name,
    'sessionId': '${uid}_activity_3',
    'activityId': activityId,
    'activityTitle': activityTitle,
    'activityNumber': 3,
    'itemId': i.id,
    'itemName': i.name,
    'imageStoragePath': i.storagePath,
    'imageDownloadURL': i.imageUrl,
    'imageUrl': i.imageUrl,
    'isFound': true,
    'isSkipped': false,
    'createdAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
  };
  Future<String?> _group(String uid) async {
    try {
      return await GroupService.instance.restoreGroupForUser(uid);
    } catch (_) {
      return null;
    }
  }

  Future<void> _mirror(
    String uid,
    TreasureHuntState s,
    TreasureItem item,
    String name,
  ) async {
    final code = await _group(uid);
    if (code == null) return;
    final batch = _db.batch();
    batch.set(
      _db
          .collection('groups')
          .doc(code)
          .collection('sessions')
          .doc('${uid}_activity_3'),
      _summary(uid, s),
      SetOptions(merge: true),
    );
    if (item.status == TreasureStatus.completed) {
      final data = _record(uid, item, name);
      batch.set(
        _db
            .collection('groups')
            .doc(code)
            .collection('treasureRecords')
            .doc('${uid}_treasure_${item.id}'),
        data,
        SetOptions(merge: true),
      );
      if (item.imageUrl?.isNotEmpty ?? false) {
        batch.set(
          _db
              .collection('groups')
              .doc(code)
              .collection('discoveries')
              .doc('${uid}_treasure_${item.id}'),
          {...data, 'discoveryType': 'treasure'},
          SetOptions(merge: true),
        );
      }
    }
    await batch.commit();
  }

  Future<void> _mirrorFinal(String uid, TreasureHuntState s) async {
    final code = await _group(uid);
    if (code == null) return;
    final ref = _db
        .collection('groups')
        .doc(code)
        .collection('sessions')
        .doc('${uid}_activity_3');
    await _db.runTransaction((tx) async {
      final old = await tx.get(ref);
      tx.set(ref, {
        ..._summary(uid, s),
        'status': 'completed',
        'isCompleted': true,
        'progress': 1.0,
        'percentage': 100,
        if (old.data()?['completedAt'] == null)
          'completedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  }

  DateTime? _date(dynamic value) => value is Timestamp
      ? value.toDate()
      : value is DateTime
      ? value
      : value is String
      ? DateTime.tryParse(value)
      : null;
}
