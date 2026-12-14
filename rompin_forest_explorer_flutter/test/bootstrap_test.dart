import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rompin_forest_explorer/main.dart';

void main() {
  testWidgets(
    'startup failure offers retry and mounts the app only after success',
    (tester) async {
      var attempts = 0;
      await tester.pumpWidget(
        AppBootstrap(
          initialize: () async {
            if (++attempts == 1) throw StateError('unavailable');
          },
          readyBuilder: (_) => const MaterialApp(home: Text('Ready')),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Aplikasi belum dapat dimulakan'),
        findsOneWidget,
      );
      expect(find.text('Ready'), findsNothing);
      await tester.tap(find.text('Cuba lagi'));
      await tester.pumpAndSettle();
      expect(find.text('Ready'), findsOneWidget);
      expect(attempts, 2);
    },
  );
  testWidgets('startup displays progress while initialization is pending', (
    tester,
  ) async {
    final pending = Completer<void>();
    await tester.pumpWidget(
      AppBootstrap(
        initialize: () => pending.future,
        readyBuilder: (_) => const MaterialApp(home: Text('Ready')),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    pending.complete();
    await tester.pumpAndSettle();
    expect(find.text('Ready'), findsOneWidget);
  });
}
