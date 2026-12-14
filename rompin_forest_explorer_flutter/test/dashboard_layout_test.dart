import 'support/visual_qa.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:rompin_forest_explorer/models/student_activity_progress.dart';
import 'package:rompin_forest_explorer/models/student_discovery.dart';
import 'package:rompin_forest_explorer/services/activity_data_service.dart';
import 'package:rompin_forest_explorer/theme/app_theme.dart';
import 'package:rompin_forest_explorer/viewmodels/auth_viewmodel.dart';
import 'package:rompin_forest_explorer/views/student/student_home_view.dart';
import 'package:rompin_forest_explorer/views/student/student_activities_view.dart';
import 'package:rompin_forest_explorer/views/student/student_explore_view.dart';
import 'package:rompin_forest_explorer/views/student/student_discoveries_view.dart';
import 'package:rompin_forest_explorer/views/student/student_profile_view.dart';
import 'package:rompin_forest_explorer/views/facilitator/facilitator_dashboard_view.dart';
import 'package:rompin_forest_explorer/views/facilitator/facilitator_students_view.dart';
import 'package:rompin_forest_explorer/views/facilitator/facilitator_activities_view.dart';
import 'package:rompin_forest_explorer/views/facilitator/facilitator_reports_view.dart';
import 'package:rompin_forest_explorer/views/facilitator/facilitator_participant_detail_view.dart';
import 'package:rompin_forest_explorer/views/facilitator/facilitator_profile_view.dart';

// Test-only snapshot adapter; production code never implements this SDK type.
// ignore: subtype_of_sealed_class
class FixtureDocument implements QueryDocumentSnapshot<Map<String, dynamic>> {
  FixtureDocument(this.id, this.value);
  @override
  final String id;
  final Map<String, dynamic> value;
  @override
  Map<String, dynamic> data() => value;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ActivityDataBundle bundle(bool populated) {
  List<QueryDocumentSnapshot<Map<String, dynamic>>> docs(String type) =>
      !populated
      ? []
      : [
          FixtureDocument('$type-test', {
            'id': '$type-test',
            'ownerId': 'test',
            'participantId': 'test',
            'userId': 'test',
            'name': 'Peserta ujian dengan nama yang panjang',
            'studentName': 'Peserta ujian',
            'fullName': 'Peserta ujian',
            'role': 'student',
            'activityNumber': 1,
            'objectName': 'Pokok',
            'category': 'Pokok',
            'title': 'Karya alam',
            'isCompleted': true,
            'progress': 1.0,
            'createdAt': DateTime(2026, 1, 1),
            'updatedAt': DateTime(2026, 1, 1),
            'startedAt': DateTime(2026, 1, 1),
          }),
        ];
  return ActivityDataBundle(
    groupCode: populated ? 'ABC123' : null,
    members: docs('member'),
    participants: docs('participant'),
    sessions: docs('session'),
    observations: docs('observation'),
    sensoryRecords: docs('sensory'),
    treasureRecords: docs('treasure'),
    artworks: docs('artwork'),
    discoveries: [],
  );
}

void main() {
  setUpAll(loadQaFonts);
  for (final size in [
    const Size(320, 568),
    const Size(844, 390),
    const Size(768, 1024),
  ]) {
    for (final mode in ['empty', 'populated', 'error']) {
      final full = mode == 'populated';
      Future<ActivityDataBundle> load() async {
        if (mode == 'error') throw StateError('offline');
        return bundle(full);
      }

      Future<Map<int, StudentActivityProgress>> progress() async {
        if (mode == 'error') throw StateError('offline');
        return full
            ? {
                for (var i = 1; i <= 4; i++)
                  i: StudentActivityProgress(
                    activityNumber: i,
                    progress: 1,
                    isCompleted: true,
                  ),
              }
            : {};
      }

      Future<StudentDiscoveryResult> discoveries() async {
        if (mode == 'error') throw StateError('offline');
        return StudentDiscoveryResult(
          items: !full
              ? []
              : [
                  StudentDiscovery(
                    id: 'test',
                    participantId: 'test',
                    title: 'Pokok yang ditemui',
                    subtitle: 'Jelajah Hutan',
                    type: StudentDiscoveryType.observation,
                    createdAt: DateTime(2026, 1, 1),
                    imageValue: '',
                    imageUrl: null,
                    source: 'fixture',
                  ),
                ],
          sourceErrors: [],
        );
      }

      final screens = <String, Widget>{
        'student home': StudentHomeView(
          participantID: 'test',
          participantName: 'Peserta',
          loadProgress: progress,
        ),
        'student activities': StudentActivitiesView(
          participantID: 'test',
          loadProgress: progress,
        ),
        'student explore': StudentExploreView(
          participantID: 'test',
          loadDiscoveries: discoveries,
        ),
        'student discoveries': StudentDiscoveriesView(
          participantID: 'test',
          loadDiscoveries: discoveries,
        ),
        'student profile': StudentProfileView(
          participantID: 'test',
          participantName: 'Peserta',
          loadProgress: progress,
          loadDiscoveries: discoveries,
          loadGroup: () async => full ? 'ABC123' : null,
        ),
        'facilitator dashboard': FacilitatorDashboardView(loadData: load),
        'facilitator students': FacilitatorStudentsView(loadData: load),
        'facilitator activities': FacilitatorActivitiesView(loadData: load),
        'facilitator reports': FacilitatorReportsView(loadData: load),
        'participant detail': FacilitatorParticipantDetailView(
          participant: const {'id': 'test', 'name': 'Peserta'},
          loadData: load,
        ),
        'facilitator profile': FacilitatorProfileView(loadData: load),
      };
      for (final entry in screens.entries) {
        testWidgets('${entry.key} $mode at $size', (tester) async {
          final originalErrorHandler = FlutterError.onError;
          FlutterError.onError = (details) {
            debugPrint(details.toString());
            originalErrorHandler?.call(details);
          };
          addTearDown(() => FlutterError.onError = originalErrorHandler);
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final auth = AuthViewModel(initialize: false);
          await tester.pumpWidget(
            ChangeNotifierProvider<AuthViewModel>.value(
              value: auth,
              child: MaterialApp(
                theme: visualQaTheme(AppTheme.lightTheme),
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: const TextScaler.linear(1.6)),
                  child: child!,
                ),
                home: entry.value,
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          if (size == const Size(320, 568) && mode == 'populated') {
            await captureQaScreen(tester, entry.key);
          }
          final scrolls = find.byType(Scrollable);
          if (scrolls.evaluate().isNotEmpty) {
            for (var i = 0; i < 8; i++) {
              await tester.drag(scrolls.first, const Offset(0, -300));
              await tester.pump();
              expect(tester.takeException(), isNull);
            }
          }
          await tester.pumpWidget(const SizedBox());
          auth.dispose();
          await tester.pump();
        });
      }
    }
  }
}
