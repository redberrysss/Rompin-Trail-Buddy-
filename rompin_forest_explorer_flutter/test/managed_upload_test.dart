import 'dart:async';
import 'dart:typed_data';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rompin_forest_explorer/services/managed_upload.dart';

class Snapshot implements TaskSnapshot {
  @override
  int get bytesTransferred => 5;
  @override
  int get totalBytes => 10;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class Upload implements UploadTask {
  final result = Completer<TaskSnapshot>();
  final events = StreamController<TaskSnapshot>.broadcast(sync: true);
  bool cancelled = false;
  @override
  Stream<TaskSnapshot> get snapshotEvents => events.stream;
  @override
  Future<bool> cancel() async {
    cancelled = true;
    return true;
  }

  @override
  Future<TaskSnapshot> timeout(
    Duration timeLimit, {
    FutureOr<TaskSnapshot> Function()? onTimeout,
  }) => result.future.timeout(timeLimit, onTimeout: onTimeout);
  @override
  Future<R> then<R>(
    FutureOr<R> Function(TaskSnapshot) onValue, {
    Function? onError,
  }) => result.future.then(onValue, onError: onError);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class Destination implements Reference {
  final upload = Upload();
  int starts = 0, urlReads = 0;
  SettableMetadata? metadata;
  @override
  UploadTask putData(Uint8List bytes, [SettableMetadata? metadata]) {
    starts++;
    this.metadata = metadata;
    return upload;
  }

  @override
  Future<String> getDownloadURL() async {
    urlReads++;
    return 'https://example.test/image.png';
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test(
    'successful upload preserves MIME, reports progress and removes its listener',
    () async {
      final target = Destination();
      addTearDown(target.upload.events.close);
      final progress = <double>[];
      final sent = ManagedUpload.send(
        target,
        bytes: Uint8List(10),
        metadata: SettableMetadata(contentType: 'image/png'),
        onProgress: progress.add,
      );
      target.upload.events.add(Snapshot());
      target.upload.result.complete(Snapshot());
      expect(await sent, 'https://example.test/image.png');
      expect(target.metadata!.contentType, 'image/png');
      expect(progress, [.5]);
      expect(target.upload.events.hasListener, isFalse);
    },
  );
  test('timeout cancels the upload and never reports a download URL', () async {
    final target = Destination();
    addTearDown(target.upload.events.close);
    await expectLater(
      ManagedUpload.send(
        target,
        bytes: Uint8List(10),
        timeout: const Duration(milliseconds: 10),
      ),
      throwsA(isA<TimeoutException>()),
    );
    expect(target.upload.cancelled, isTrue);
    expect(target.urlReads, 0);
    expect(target.upload.events.hasListener, isFalse);
  });
  test(
    'failed upload removes its listener and propagates one failure',
    () async {
      final target = Destination();
      addTearDown(target.upload.events.close);
      final sent = ManagedUpload.send(target, bytes: Uint8List(10));
      final checked = expectLater(sent, throwsStateError);
      target.upload.events.addError(StateError('failed'));
      target.upload.result.completeError(StateError('failed'));
      await checked;
      expect(target.upload.events.hasListener, isFalse);
      expect(target.urlReads, 0);
    },
  );
  test('empty or oversized images never start an upload', () async {
    final target = Destination();
    addTearDown(target.upload.events.close);
    await expectLater(
      ManagedUpload.send(target, bytes: Uint8List(0)),
      throwsStateError,
    );
    await expectLater(
      ManagedUpload.send(target, bytes: Uint8List(10 * 1024 * 1024)),
      throwsStateError,
    );
    expect(target.starts, 0);
  });
}
