import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:rompin_forest_explorer/services/nature_recognition_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('google_mlkit_image_labeler');
  late Directory temp;
  late File photo;
  late List<String> calls;
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('nature_recognition_test');
    photo = await File(
      '${temp.path}/photo.png',
    ).writeAsBytes(img.encodePng(img.Image(width: 32, height: 32)));
    calls = [];
  });
  tearDown(() async {
    messenger.setMockMethodCallHandler(channel, null);
    await temp.delete(recursive: true);
  });

  void respond(FutureOr<dynamic> Function() result) {
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      if (call.method == 'vision#closeImageLabelDetector') return null;
      expect((call.arguments as Map)['imageData']['path'], photo.path);
      return result();
    });
  }

  test(
    'real image bytes are forwarded to ML Kit and native resources close',
    () async {
      respond(
        () => [
          {'text': 'Food', 'confidence': .99, 'index': 0},
          {'text': 'Flower', 'confidence': .92, 'index': 1},
        ],
      );
      final prediction = await NatureRecognitionService().recognize(photo.path);
      expect(prediction!.category, 'Bunga');
      expect(prediction.isReliable, isTrue);
      expect(prediction.confidence, .92);
      expect(calls.last, 'vision#closeImageLabelDetector');
    },
  );
  test('low confidence remains uncertain', () async {
    respond(
      () => [
        {'text': 'Bird', 'confidence': .45, 'index': 1},
      ],
    );
    final prediction = await NatureRecognitionService().recognize(photo.path);
    expect(prediction!.isReliable, isFalse);
  });
  test('empty and unrelated labels produce no nature prediction', () async {
    respond(
      () => [
        {'text': 'Furniture', 'confidence': .98, 'index': 1},
      ],
    );
    expect(await NatureRecognitionService().recognize(photo.path), isNull);
    respond(() => []);
    expect(await NatureRecognitionService().recognize(photo.path), isNull);
  });
  test('native failure provides recovery and closes resources', () async {
    respond(() => throw PlatformException(code: 'inference_failed'));
    await expectLater(
      NatureRecognitionService().recognize(photo.path),
      throwsA(isA<RecognitionFailure>()),
    );
    expect(calls.last, 'vision#closeImageLabelDetector');
  });
  test('timeout provides recovery and closes resources', () async {
    respond(() => Completer<dynamic>().future);
    await expectLater(
      NatureRecognitionService(
        inferenceTimeout: const Duration(milliseconds: 20),
      ).recognize(photo.path),
      throwsA(isA<RecognitionFailure>()),
    );
    expect(calls.last, 'vision#closeImageLabelDetector');
  });
  test(
    'corrupt, empty and missing images never reach native inference',
    () async {
      respond(() => []);
      await photo.writeAsString('not an image');
      final service = NatureRecognitionService();
      await expectLater(
        service.recognize(photo.path),
        throwsA(
          isA<RecognitionFailure>().having(
            (e) => e.invalidImage,
            'invalid image',
            true,
          ),
        ),
      );
      await photo.writeAsBytes([]);
      await expectLater(
        service.recognize(photo.path),
        throwsA(isA<RecognitionFailure>()),
      );
      await photo.delete();
      await expectLater(
        service.recognize(photo.path),
        throwsA(isA<RecognitionFailure>()),
      );
      expect(calls, isEmpty);
    },
  );
  test('invalid model scores cannot become predictions', () {
    expect(
      NaturePrediction.select([
        const NaturePrediction('Tree', double.nan),
        const NaturePrediction('Bird', 1.1),
        const NaturePrediction('Flower', -.2),
      ]),
      isNull,
    );
  });
}
