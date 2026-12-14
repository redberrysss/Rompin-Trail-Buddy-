import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rompin_forest_explorer/views/student/student_group_card.dart';

void main() {
  testWidgets(
    'failed invitation preserves the account recovery form and permits retry',
    (tester) async {
      var attempts = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StudentGroupCard(
              userId: 'existing-account',
              userName: 'Peserta',
              loadGroup: () async => null,
              joinGroup: (code) async {
                expect(code, 'ABC123');
                if (++attempts == 1) throw StateError('offline');
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'abc123');
      await tester.tap(find.text('Sertai kumpulan'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Kumpulan belum disahkan'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'abc123',
      );
      await tester.tap(find.text('Sertai kumpulan'));
      await tester.pumpAndSettle();
      expect(find.text('Kod kumpulan: ABC123'), findsOneWidget);
      expect(attempts, 2);
    },
  );
  testWidgets('membership load failure requires reload before joining', (
    tester,
  ) async {
    var loads = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StudentGroupCard(
            userId: 'existing-account',
            userName: 'Peserta',
            loadGroup: () async {
              if (++loads == 1) throw StateError('offline');
              return 'EXISTING';
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.text('Muat semula kumpulan'));
    await tester.pumpAndSettle();
    expect(find.text('Kod kumpulan: EXISTING'), findsOneWidget);
    expect(find.text('Sertai kumpulan'), findsNothing);
  });
}
