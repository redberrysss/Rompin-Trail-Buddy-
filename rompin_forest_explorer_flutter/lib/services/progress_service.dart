import 'package:cloud_firestore/cloud_firestore.dart';

class ProgressService {
  static final ProgressService instance = ProgressService._();
  ProgressService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<Map<String, dynamic>?> getProgress(
    String userId,
    String activityId,
  ) async {
    final doc = await _firestore
        .collection('users')
        .doc(userId)
        .collection('progress')
        .doc(activityId)
        .get();
    return doc.data();
  }

  Future<void> saveProgress(
    String userId,
    String activityId,
    Map<String, dynamic> data,
  ) async {
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('progress')
        .doc(activityId)
        .set(data, SetOptions(merge: true));
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> streamProgress(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('progress')
        .orderBy('updatedAt', descending: true)
        .snapshots();
  }
}
