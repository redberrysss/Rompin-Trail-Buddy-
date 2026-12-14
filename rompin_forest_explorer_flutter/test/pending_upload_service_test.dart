import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:rompin_forest_explorer/services/pending_upload_service.dart';

void main() {
  late Directory directory;
  late Box box;
  String? account;
  late PendingUploadService queue;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('rompin_queue');
    box = await Hive.openBox('uploads', path: directory.path);
    account = 'a';
    queue = PendingUploadService(box: box, currentUserId: () => account);
  });
  tearDown(() async {
    await box.close();
    await directory.delete(recursive: true);
  });
  test('concurrent additions are not lost', () async {
    await Future.wait([
      queue.addPendingUpload({'id': 'one'}),
      queue.addPendingUpload({'id': 'two'}),
    ]);
    expect(queue.getPendingUploads().map((e) => e['id']), ['one', 'two']);
  });
  test(
    'reading and clearing one account preserves other accounts and unknown legacy entries',
    () async {
      await box.put('pendingUploads', [
        {'id': 'legacy'},
        'opaque-legacy-entry',
      ]);
      await queue.addPendingUpload({'id': 'a-one'});
      account = 'b';
      await queue.addPendingUpload({'id': 'b-one'});
      expect(queue.getPendingUploads().map((e) => e['id']), ['b-one']);
      await queue.clearPendingUploads();
      account = 'a';
      expect(queue.getPendingUploads().single['id'], 'a-one');
      expect(
        (box.get('pendingUploads') as List).whereType<Map>().any(
          (e) => e['id'] == 'legacy',
        ),
        isTrue,
      );
    },
  );
  test(
    'removal uses the current account index rather than the global queue index',
    () async {
      await queue.addPendingUpload({'id': 'a-one'});
      account = 'b';
      await queue.addPendingUpload({'id': 'b-one'});
      await queue.removePendingUpload(0);
      account = 'a';
      expect(queue.getPendingUploads().single['id'], 'a-one');
    },
  );
  test('signed-out and mismatched-owner mutations are rejected', () async {
    expect(() => queue.addPendingUpload({'ownerId': 'b'}), throwsStateError);
    account = null;
    expect(queue.getPendingUploads(), isEmpty);
    expect(queue.clearPendingUploads, throwsStateError);
  });
}
