import 'package:firebase_auth/firebase_auth.dart';
import 'package:hive/hive.dart';

class PendingUploadService {
  PendingUploadService({Box? box, String? Function()? currentUserId})
    : _providedBox = box,
      _currentUserId =
          currentUserId ?? (() => FirebaseAuth.instance.currentUser?.uid);
  static final PendingUploadService instance = PendingUploadService();
  final Box? _providedBox;
  final String? Function() _currentUserId;
  Future<void> _writes = Future<void>.value();
  Box get _box => _providedBox ?? Hive.box('offlineData');
  String? get _uid {
    try {
      return _currentUserId();
    } catch (_) {
      return null;
    }
  }

  List<dynamic> _all() =>
      List<dynamic>.from(_box.get('pendingUploads', defaultValue: []));
  String _requireUser() =>
      _uid ?? (throw StateError('Sila log masuk untuk mengurus muat naik.'));
  Future<void> _update(void Function(List<dynamic>) change) {
    final next = _writes.then((_) async {
      final records = _all();
      change(records);
      await _box.put('pendingUploads', records);
    });
    _writes = next.catchError((Object error) {});
    return next;
  }

  Future<void> addPendingUpload(Map<String, dynamic> data) {
    final uid = _requireUser();
    final owner = data['ownerId']?.toString();
    if (owner != null && owner != uid) {
      throw StateError('Muat naik tidak sepadan dengan akaun semasa.');
    }
    final entry = {...data, 'ownerId': uid};
    return _update((records) => records.add(entry));
  }

  List<Map<String, dynamic>> getPendingUploads() {
    final uid = _uid;
    if (uid == null) return [];
    return _all()
        .whereType<Map>()
        .where((entry) => entry['ownerId'] == uid)
        .map((entry) => Map<String, dynamic>.from(entry))
        .toList();
  }

  Future<void> clearPendingUploads() {
    final uid = _requireUser();
    return _update(
      (records) => records.removeWhere(
        (entry) => entry is Map && entry['ownerId'] == uid,
      ),
    );
  }

  Future<void> removePendingUpload(int index) {
    final uid = _requireUser();
    return _update((records) {
      final positions = [
        for (var i = 0; i < records.length; i++)
          if (records[i] is Map && records[i]['ownerId'] == uid) i,
      ];
      if (index >= 0 && index < positions.length) {
        records.removeAt(positions[index]);
      }
    });
  }
}
