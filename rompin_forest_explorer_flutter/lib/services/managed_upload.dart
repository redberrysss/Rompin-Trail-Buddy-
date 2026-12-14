import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:firebase_storage/firebase_storage.dart';

/// Bounded uploads with a single error path and no leaked progress listener.
class ManagedUpload {
  static Future<String> send(
    Reference reference, {
    File? file,
    Uint8List? bytes,
    SettableMetadata? metadata,
    void Function(double progress)? onProgress,
    Duration timeout = const Duration(seconds: 45),
  }) async {
    if ((file == null) == (bytes == null)) {
      throw ArgumentError('Supply one upload source.');
    }
    final length = bytes?.length ?? await file!.length();
    final limit = metadata?.contentType?.startsWith('audio/') == true ? 50 : 10;
    if (length == 0 || length >= limit * 1024 * 1024) {
      throw StateError('Fail kosong atau terlalu besar untuk dimuat naik.');
    }
    final task = bytes != null
        ? reference.putData(bytes, metadata)
        : reference.putFile(file!, metadata);
    final subscription = task.snapshotEvents.listen(
      (snapshot) {
        if (snapshot.totalBytes > 0) {
          onProgress?.call(
            (snapshot.bytesTransferred / snapshot.totalBytes).clamp(0, 1),
          );
        }
      },
      onError: (Object error) {
        /* The awaited upload reports this error. */
      },
    );
    try {
      await task.timeout(
        timeout,
        onTimeout: () async {
          try {
            await task.cancel().timeout(const Duration(seconds: 3));
          } catch (_) {
            /* Report timeout even if cancellation fails. */
          }
          throw TimeoutException(
            'Muat naik tamat masa. Semak sambungan dan cuba lagi.',
          );
        },
      );
      return await reference.getDownloadURL().timeout(
        const Duration(seconds: 15),
      );
    } finally {
      await subscription.cancel();
    }
  }
}
