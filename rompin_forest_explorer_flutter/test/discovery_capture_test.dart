import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:rompin_forest_explorer/theme/app_theme.dart';
import 'package:rompin_forest_explorer/services/nature_recognition_service.dart';
import 'package:rompin_forest_explorer/views/student/discovery_capture_screen.dart';

void main() {
  const permissions = MethodChannel('flutter.baseflow.com/permissions/methods');
  const picker = MethodChannel('plugins.flutter.io/image_picker');
  const labeler = MethodChannel('google_mlkit_image_labeler');
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = binding.defaultBinaryMessenger;
  setUpAll(() async {
    final font = FontLoader('Roboto');
    for (final file in ['Roboto-Regular.ttf', 'Roboto-Bold.ttf']) {
      font.addFont(
        File('test/fonts/$file').readAsBytes().then(ByteData.sublistView),
      );
    }
    await font.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });
  late Directory temp;
  late String photo;
  setUp(() async {
    temp = await Directory.systemTemp.createTemp('capture_ui');
    photo = '${temp.path}/photo.png';
    await File(
      photo,
    ).writeAsBytes(img.encodePng(img.Image(width: 100, height: 100)));
  });
  tearDown(() async {
    for (final channel in [permissions, picker, labeler]) {
      messenger.setMockMethodCallHandler(channel, null);
    }
    await temp.delete(recursive: true);
  });

  Future<void> open(
    WidgetTester tester, {
    double scale = 1,
    double? confidence,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme.copyWith(
          textTheme: AppTheme.lightTheme.textTheme.apply(fontFamily: 'Roboto'),
          appBarTheme: AppTheme.lightTheme.appBarTheme.copyWith(
            titleTextStyle: AppTheme.lightTheme.appBarTheme.titleTextStyle
                ?.copyWith(fontFamily: 'Roboto'),
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: AppTheme.lightTheme.filledButtonTheme.style?.copyWith(
              textStyle: WidgetStatePropertyAll(
                AppTheme.lightTheme.filledButtonTheme.style?.textStyle
                    ?.resolve({})
                    ?.copyWith(fontFamily: 'Roboto'),
              ),
            ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: AppTheme.lightTheme.outlinedButtonTheme.style?.copyWith(
              textStyle: WidgetStatePropertyAll(
                AppTheme.lightTheme.outlinedButtonTheme.style?.textStyle
                    ?.resolve({})
                    ?.copyWith(fontFamily: 'Roboto'),
              ),
            ),
          ),
        ),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: DiscoveryCaptureScreen(
          recognize: confidence == null
              ? null
              : (_) async => NaturePrediction('Flower', confidence),
        ),
      ),
    );
  }

  Future<void> finishNativeWork(WidgetTester tester) async {
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 150));
    });
    await tester.pumpAndSettle();
  }

  void infer(double confidence) {
    messenger.setMockMethodCallHandler(picker, (_) async => photo);
    messenger.setMockMethodCallHandler(
      labeler,
      (call) async => call.method.contains('close')
          ? null
          : [
              {'text': 'Flower', 'confidence': confidence, 'index': 1},
            ],
    );
  }

  testWidgets(
    'permanently denied camera exposes settings and gallery recovery',
    (tester) async {
      messenger.setMockMethodCallHandler(permissions, (call) async => {1: 4});
      await open(tester);
      await tester.tap(find.text('Ambil gambar'));
      await tester.pumpAndSettle();
      expect(find.text('Buka tetapan'), findsOneWidget);
      expect(find.text('Galeri'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('camera cancellation leaves capture available', (tester) async {
    messenger.setMockMethodCallHandler(permissions, (_) async => {1: 1});
    messenger.setMockMethodCallHandler(picker, (_) async => null);
    await open(tester);
    await tester.tap(find.text('Ambil gambar'));
    await tester.pumpAndSettle();
    expect(find.text('Ambil gambar'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });
  testWidgets(
    'gallery recognition previews confidence and validates confirmation',
    (tester) async {
      infer(.92);
      await open(tester, confidence: .92);
      await tester.tap(find.text('Galeri'));
      await finishNativeWork(tester);
      expect(find.textContaining('Cadangan AI: Bunga (92%)'), findsOneWidget);
      await tester.scrollUntilVisible(find.byType(TextFormField), 150);
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField))
            .controller!
            .text,
        'Bunga',
      );
      await tester.enterText(find.byType(TextFormField), '');
      await tester.scrollUntilVisible(
        find.text('Sahkan & simpan'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Sahkan & simpan'));
      await tester.pumpAndSettle();
      expect(find.text('Masukkan nama objek.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('uncertain predictions do not prefill a confirmed name', (
    tester,
  ) async {
    infer(.45);
    await open(tester, confidence: .45);
    await tester.tap(find.text('Galeri'));
    await finishNativeWork(tester);
    expect(find.textContaining('AI kurang pasti'), findsOneWidget);
    await tester.scrollUntilVisible(find.byType(TextFormField), 150);
    expect(
      tester.widget<TextFormField>(find.byType(TextFormField)).controller!.text,
      isEmpty,
    );
    expect(find.text('Analisis semula'), findsOneWidget);
  });
  for (final size in [const Size(320, 568), const Size(844, 390)]) {
    testWidgets('capture remains usable at $size with large text', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await open(tester, scale: 2);
      await tester.scrollUntilVisible(find.text('Galeri'), 200);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('confirmation returns one discovery without popping the parent', (
    tester,
  ) async {
    infer(.92);
    var confirmations = 0;
    CapturedDiscovery? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                saved = await Navigator.push<CapturedDiscovery>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => DiscoveryCaptureScreen(
                      recognize: (_) async =>
                          const NaturePrediction('Flower', .92),
                    ),
                  ),
                );
                if (saved != null) confirmations++;
              },
              child: const Text('Open capture'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open capture'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Galeri'));
    await finishNativeWork(tester);
    await tester.scrollUntilVisible(
      find.text('Sahkan & simpan'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(find.byType(ListView), const Offset(0, -250));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sahkan & simpan'));
    await tester.tap(find.text('Sahkan & simpan'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(confirmations, 1);
    expect(saved!.name, 'Bunga');
    expect(saved!.category, 'Bunga');
    expect(saved!.prediction!.confidence, .92);
    expect(find.text('Open capture'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('capture visual preview', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await open(tester);
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/discovery_capture.png'),
    );
  });
}
