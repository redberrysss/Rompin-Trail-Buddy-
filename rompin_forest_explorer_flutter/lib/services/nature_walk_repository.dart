import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/nature_walk_state.dart';
import 'group_service.dart';
import 'account_scope.dart';

class NatureWalkRepository {
  NatureWalkRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _accountScope = AccountScope(
        () => (auth ?? FirebaseAuth.instance).currentUser?.uid,
      ),
      _firestore = firestore ?? FirebaseFirestore.instance;

  static const activityId = 'nature_walk';
  static const activityTitle = 'Nature Walk – Jelajah Hutan';

  final FirebaseAuth _auth;
  final AccountScope _accountScope;
  final FirebaseFirestore _firestore;

  String get _uid => _accountScope.userId;

  DocumentReference<Map<String, dynamic>> _session(String uid) => _firestore
      .collection('users')
      .doc(uid)
      .collection('activitySessions')
      .doc('${uid}_activity_1');

  Future<NatureWalkState> loadOrStart(String participantId) async {
    final uid = _uid;
    if (participantId.trim() != uid) {
      throw StateError('ID pelajar tidak sepadan dengan pengguna semasa.');
    }
    final session = _session(uid);
    final snapshot = await session.get();
    if (!snapshot.exists) {
      final batch = _firestore.batch();
      batch.set(
        session,
        _summaryData(
          uid,
          NatureWalkState(items: NatureWalkItem.defaults),
          includeStartedAt: true,
        ),
      );
      for (final item in NatureWalkItem.defaults) {
        batch.set(session.collection('items').doc(item.id), item.toFirestore());
      }
      await batch.commit();
    } else if ((await session.collection('items').limit(1).get())
        .docs
        .isEmpty) {
      await _migrateLegacyItems(uid, session);
    }
    return load(participantId);
  }

  Future<void> _migrateLegacyItems(
    String uid,
    DocumentReference<Map<String, dynamic>> session,
  ) async {
    final observations = await _firestore
        .collection('users')
        .doc(uid)
        .collection('observations')
        .where('activityNumber', isEqualTo: 1)
        .get();
    final byName = <String, Map<String, dynamic>>{};
    for (final document in observations.docs) {
      final name = document
          .data()['objectName']
          ?.toString()
          .trim()
          .toLowerCase();
      if (name != null && name.isNotEmpty) byName[name] = document.data();
    }
    final batch = _firestore.batch();
    for (final definition in NatureWalkItem.defaults) {
      final legacy = byName[definition.name.toLowerCase()];
      var item = definition;
      if (legacy != null) {
        final skipped = legacy['isSkipped'] == true;
        item = definition.copyWith(
          status: skipped
              ? ObservationStatus.skipped
              : ObservationStatus.completed,
          completionMethod: skipped
              ? 'skipped'
              : (legacy['imageDownloadURL']?.toString().isNotEmpty == true
                    ? 'camera'
                    : 'manual'),
          imageUrl: legacy['imageDownloadURL']?.toString(),
          storagePath: legacy['imageStoragePath']?.toString(),
          ocrText: legacy['ocrText']?.toString(),
        );
      }
      batch.set(session.collection('items').doc(item.id), item.toFirestore());
    }
    await batch.commit();
  }

  Future<NatureWalkState> load(String participantId) async {
    final uid = _uid;
    if (participantId.trim() != uid) {
      throw StateError('ID pelajar tidak sepadan dengan pengguna semasa.');
    }
    final session = _session(uid);
    final results = await Future.wait([
      session.get(),
      session.collection('items').get(),
    ]);
    final sessionSnapshot =
        results[0] as DocumentSnapshot<Map<String, dynamic>>;
    final itemSnapshot = results[1] as QuerySnapshot<Map<String, dynamic>>;
    final savedById = {for (final doc in itemSnapshot.docs) doc.id: doc.data()};
    final items = NatureWalkItem.defaults
        .map(
          (definition) => savedById[definition.id] == null
              ? definition
              : NatureWalkItem.fromMap(definition, savedById[definition.id]!),
        )
        .toList();
    final data = sessionSnapshot.data() ?? const <String, dynamic>{};
    final state = NatureWalkState(
      items: items,
      startedAt: _date(data['startedAt']),
      completedAt: _date(data['completedAt']),
    );
    if (_summaryIsInconsistent(data, state)) {
      await session.set(_summaryData(uid, state), SetOptions(merge: true));
    }
    return state;
  }

  Future<void> saveProcessedItem({
    required NatureWalkState state,
    required NatureWalkItem item,
    required String participantName,
  }) async {
    final uid = _uid;
    final session = _session(uid);
    final itemReference = session.collection('items').doc(item.id);
    final observationReference = _firestore
        .collection('users')
        .doc(uid)
        .collection('observations')
        .doc('nature_walk_${item.id}');
    final discoveryReference = _firestore
        .collection('users')
        .doc(uid)
        .collection('discoveries')
        .doc('nature_walk_${item.id}');

    await _firestore.runTransaction((transaction) async {
      final current = await transaction.get(itemReference);
      final currentStatus = current.data()?['status']?.toString() ?? 'pending';
      if (currentStatus != ObservationStatus.pending.name) {
        throw StateError('${item.name} telah diproses sebelum ini.');
      }
      transaction.set(itemReference, item.toFirestore());
      transaction.set(
        session,
        _summaryData(uid, state),
        SetOptions(merge: true),
      );
      if (item.status == ObservationStatus.completed &&
          item.completionMethod == 'camera' &&
          (item.imageUrl?.isNotEmpty ?? false)) {
        transaction.set(
          observationReference,
          _observationData(uid, participantName, item),
          SetOptions(merge: true),
        );
        transaction.set(discoveryReference, {
          ..._observationData(uid, participantName, item),
          'discoveryType': 'observation',
        }, SetOptions(merge: true));
      }
      transaction.set(_firestore.collection('users').doc(uid), {
        'lastDataUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });

    await _mirrorToGroup(uid, state, item, participantName);
  }

  Future<void> finalize(NatureWalkState state) async {
    final uid = _uid;
    final verifiedState = await load(uid);
    if (!verifiedState.isComplete) {
      throw StateError('Semua enam item belum diproses.');
    }
    final session = _session(uid);
    await _firestore.runTransaction((transaction) async {
      final existing = await transaction.get(session);
      transaction.set(session, {
        ..._summaryData(uid, verifiedState),
        'completedCount': verifiedState.completedCount,
        'skippedCount': verifiedState.skippedCount,
        'processedCount': verifiedState.processedCount,
        'percentage': 100,
        'progress': 1.0,
        'status': 'completed',
        'isCompleted': true,
        if (existing.data()?['completedAt'] == null)
          'completedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
    await _mirrorSession(uid, verifiedState);
  }

  Map<String, dynamic> _summaryData(
    String uid,
    NatureWalkState state, {
    bool includeStartedAt = false,
  }) => {
    'id': '${uid}_activity_1',
    'ownerId': uid,
    'participantId': uid,
    'studentId': uid,
    'activityId': activityId,
    'activityTitle': activityTitle,
    'activityNumber': 1,
    'totalItems': state.items.length,
    'completedCount': state.completedCount,
    'skippedCount': state.skippedCount,
    'processedCount': state.processedCount,
    'currentItemIndex': state.firstPendingIndex < 0
        ? state.items.length
        : state.firstPendingIndex,
    'percentage': state.percentage,
    'progress': state.progress,
    'status': state.completedAt != null
        ? 'completed'
        : state.isComplete
        ? 'ready_to_complete'
        : 'in_progress',
    'isCompleted': state.completedAt != null,
    'isSkipped': false,
    if (includeStartedAt) 'startedAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
    'createdAt': FieldValue.serverTimestamp(),
  };

  Map<String, dynamic> _observationData(
    String uid,
    String participantName,
    NatureWalkItem item,
  ) => {
    'id': 'nature_walk_${item.id}',
    'ownerId': uid,
    'participantId': uid,
    'studentId': uid,
    'studentName': participantName,
    'studentEmail': _auth.currentUser?.email,
    'sessionId': '${uid}_activity_1',
    'activityId': activityId,
    'activityTitle': activityTitle,
    'activityNumber': 1,
    'category': _category(item.id),
    'objectName': item.name,
    'itemId': item.id,
    'itemName': item.name,
    'detectedLabel': item.name,
    'imageStoragePath': item.storagePath,
    'imageDownloadURL': item.imageUrl,
    'imageUrl': item.imageUrl,
    'storagePath': item.storagePath,
    'completionMethod': 'camera',
    'ocrText': item.ocrText,
    'isConfirmed': true,
    'isSkipped': false,
    'createdAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
  };

  Future<void> _mirrorToGroup(
    String uid,
    NatureWalkState state,
    NatureWalkItem item,
    String participantName,
  ) async {
    try {
      final code = await GroupService.instance.restoreGroupForUser(uid);
      if (code == null) return;
      final batch = _firestore.batch();
      batch.set(
        _firestore
            .collection('groups')
            .doc(code)
            .collection('sessions')
            .doc('${uid}_activity_1'),
        _summaryData(uid, state),
        SetOptions(merge: true),
      );
      if (item.status == ObservationStatus.completed &&
          item.completionMethod == 'camera' &&
          (item.imageUrl?.isNotEmpty ?? false)) {
        final data = _observationData(uid, participantName, item);
        batch.set(
          _firestore
              .collection('groups')
              .doc(code)
              .collection('observations')
              .doc('${uid}_${item.id}'),
          data,
          SetOptions(merge: true),
        );
        batch.set(
          _firestore
              .collection('groups')
              .doc(code)
              .collection('discoveries')
              .doc('nature_walk_${item.id}'),
          {...data, 'discoveryType': 'observation'},
          SetOptions(merge: true),
        );
      }
      await batch.commit();
    } catch (error, stackTrace) {
      debugPrint('[NatureWalkRepository] Group mirror deferred: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> _mirrorSession(String uid, NatureWalkState state) async {
    try {
      final code = await GroupService.instance.restoreGroupForUser(uid);
      if (code == null) return;
      await _firestore
          .collection('groups')
          .doc(code)
          .collection('sessions')
          .doc('${uid}_activity_1')
          .set(_summaryData(uid, state), SetOptions(merge: true));
    } catch (error) {
      debugPrint('[NatureWalkRepository] Final group mirror deferred: $error');
    }
  }

  bool _summaryIsInconsistent(
    Map<String, dynamic> data,
    NatureWalkState state,
  ) =>
      (data['completedCount'] as num?)?.toInt() != state.completedCount ||
      (data['skippedCount'] as num?)?.toInt() != state.skippedCount ||
      (data['processedCount'] as num?)?.toInt() != state.processedCount;

  String _category(String id) =>
      {'bird', 'butterfly', 'insect'}.contains(id) ? 'animal' : 'plant';

  DateTime? _date(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return value is String ? DateTime.tryParse(value) : null;
  }
}
