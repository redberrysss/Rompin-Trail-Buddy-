import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/nature_art_models.dart';
import 'group_service.dart';
import 'account_scope.dart';

class NatureArtRepository {
  NatureArtRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _accountScope = AccountScope(
        () => (auth ?? FirebaseAuth.instance).currentUser?.uid,
      ),
      _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseAuth _auth;
  final AccountScope _accountScope;
  final FirebaseFirestore _db;
  static const activityId = 'nature_art',
      activityTitle = 'Seni Alam Semula Jadi';
  String get uid => _accountScope.userId;
  CollectionReference<Map<String, dynamic>> get _artworks =>
      _db.collection('users').doc(uid).collection('artworks');
  DocumentReference<Map<String, dynamic>> get _session => _db
      .collection('users')
      .doc(uid)
      .collection('activitySessions')
      .doc('${uid}_activity_4');
  Future<List<NatureArtwork>> loadArtworks(String participantId) async {
    if (participantId.trim() != uid) {
      throw StateError('ID pelajar tidak sepadan.');
    }
    final s = await _artworks.get();
    final items = s.docs.map(NatureArtwork.fromDoc).toList()
      ..sort(
        (a, b) =>
            (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)),
      );
    return items;
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> artworkChanges() =>
      _artworks.snapshots();
  Future<void> saveArtwork({
    required NatureArtwork artwork,
    required String studentName,
  }) async {
    final user = _auth.currentUser!;
    final artRef = _artworks.doc(artwork.id);
    final discovery = _db
        .collection('users')
        .doc(uid)
        .collection('discoveries')
        .doc(artwork.id);
    final data = <String, dynamic>{
      'id': artwork.id,
      'artworkId': artwork.id,
      'ownerId': uid,
      'participantId': uid,
      'studentId': uid,
      'studentName': studentName,
      'studentEmail': user.email ?? '',
      'sessionId': '${uid}_activity_4',
      'activityId': activityId,
      'activityTitle': activityTitle,
      'activityNumber': 4,
      'title': artwork.title,
      'mode': artwork.mode,
      'artworkType': artwork.mode,
      'background': artwork.background,
      'sourceImageIds': artwork.elements
          .where((e) => e.sourceDiscoveryId != null)
          .map((e) => e.sourceDiscoveryId)
          .toSet()
          .toList(),
      'elements': artwork.elements.map((e) => e.toMap()).toList(),
      'imageUrl': artwork.imageUrl,
      'artworkDownloadURL': artwork.imageUrl,
      'storagePath': artwork.storagePath,
      'artworkStoragePath': artwork.storagePath,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    await _db.runTransaction((tx) async {
      final oldArt = await tx.get(artRef);
      final oldDiscovery = await tx.get(discovery);
      final oldSession = await tx.get(_session);
      tx.set(artRef, {
        ...data,
        if (!oldArt.exists) 'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      tx.set(discovery, {
        ...data,
        'discoveryType': 'artwork',
        'itemName': artwork.title,
        if (!oldDiscovery.exists) 'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      tx.set(_session, {
        'id': '${uid}_activity_4',
        'ownerId': uid,
        'participantId': uid,
        'studentId': uid,
        'activityId': activityId,
        'activityTitle': activityTitle,
        'activityNumber': 4,
        'completedCount': 1,
        'skippedCount': 0,
        'processedCount': 1,
        'totalItems': 1,
        'percentage': 100,
        'progress': 1.0,
        'status': 'completed',
        'isCompleted': true,
        'isSkipped': false,
        if (!oldSession.exists) 'startedAt': FieldValue.serverTimestamp(),
        if (oldSession.data()?['completedAt'] == null)
          'completedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      tx.set(_db.collection('users').doc(uid), {
        'lastDataUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
    await _mirror(artwork, data);
  }

  Future<void> _mirror(NatureArtwork artwork, Map<String, dynamic> data) async {
    String? code;
    try {
      code = await GroupService.instance.restoreGroupForUser(uid);
    } catch (_) {
      return;
    }
    if (code == null) return;
    final group = _db.collection('groups').doc(code);
    final art = group.collection('artworks').doc(artwork.id),
        discovery = group.collection('discoveries').doc(artwork.id),
        session = group.collection('sessions').doc('${uid}_activity_4');
    final batch = _db.batch();
    batch.set(art, {
      ...data,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    batch.set(discovery, {
      ...data,
      'discoveryType': 'artwork',
      'itemName': artwork.title,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    batch.set(session, {
      'id': '${uid}_activity_4',
      'ownerId': uid,
      'participantId': uid,
      'studentId': uid,
      'activityId': activityId,
      'activityTitle': activityTitle,
      'activityNumber': 4,
      'completedCount': 1,
      'skippedCount': 0,
      'processedCount': 1,
      'totalItems': 1,
      'percentage': 100,
      'progress': 1.0,
      'status': 'completed',
      'isCompleted': true,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await batch.commit();
  }
}
