import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rompin_forest_explorer/views/activities/nature_walk_intro_screen.dart';

void main() {
  testWidgets('Nature Walk intro fits narrow screen at 1.4 text scale', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.4)),
          child: child!,
        ),
        home: NatureWalkIntroScreen(
          onBack: () {},
          onStart: () {},
          onTabSelected: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Berjalan dalam Kumpulan'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.byType(PageView));
    await tester.pumpAndSettle();
    for (final title in [
      'Perhatikan Sekitar',
      'Ambil Gambar',
      'Lengkapkan Pemerhatian',
    ]) {
      await tester.drag(find.byType(PageView), const Offset(-280, 0));
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
