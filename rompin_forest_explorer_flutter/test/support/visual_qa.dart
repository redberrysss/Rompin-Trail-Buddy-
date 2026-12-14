import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const captureVisualQa = bool.fromEnvironment('QA_SCREENSHOTS');

Future<void> loadQaFonts() async {
  if (!captureVisualQa) return;
  final font = FontLoader('Roboto');
  for (final name in ['Roboto-Regular.ttf', 'Roboto-Bold.ttf']) {
    font.addFont(
      File('test/fonts/$name').readAsBytes().then(ByteData.sublistView),
    );
  }
  await font.load();
  await (FontLoader('Nunito')..addFont(
        File(
          'assets/fonts/Nunito.ttf',
        ).readAsBytes().then(ByteData.sublistView),
      ))
      .load();
  // Explicit app-bar styles otherwise inherit the test engine's Ahem font.
  final fallback = FontLoader('Ahem');
  for (final name in ['Roboto-Regular.ttf', 'Roboto-Bold.ttf']) {
    fallback.addFont(
      File('test/fonts/$name').readAsBytes().then(ByteData.sublistView),
    );
  }
  await fallback.load();
  await (FontLoader(
    'MaterialIcons',
  )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
}

Future<void> captureQaScreen(WidgetTester tester, String name) async {
  if (!captureVisualQa) return;
  await tester.pumpAndSettle();
  await expectLater(
    find.byType(Scaffold).first,
    matchesGoldenFile(
      'goldens/qa_${name.replaceAll(RegExp('[^a-z0-9]+'), '_')}.png',
    ),
  );
}

// App bars use an explicit style; give fixture snapshots a real font too.
ThemeData visualQaTheme(ThemeData theme) => theme;
