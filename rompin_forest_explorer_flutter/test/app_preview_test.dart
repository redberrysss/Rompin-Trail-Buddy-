import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:rompin_forest_explorer/models/student_activity_progress.dart';
import 'package:rompin_forest_explorer/models/student_discovery.dart';
import 'package:rompin_forest_explorer/services/activity_data_service.dart';
import 'package:rompin_forest_explorer/theme/app_theme.dart';
import 'package:rompin_forest_explorer/viewmodels/auth_viewmodel.dart';
import 'package:rompin_forest_explorer/views/auth/login_view.dart';
import 'package:rompin_forest_explorer/views/auth/role_selection_view.dart';
import 'package:rompin_forest_explorer/views/calm/calm_sound_view.dart';
import 'package:rompin_forest_explorer/views/main_tab_view.dart';
import 'package:rompin_forest_explorer/views/student/discovery_capture_screen.dart';

import 'support/visual_qa.dart';

class _FacilitatorAuth extends AuthViewModel {
  _FacilitatorAuth() : super(initialize: false);
  @override
  bool get isFasilitator => true;
}

/// Phone-size pictures of the real screens, with sample data. macOS only:
/// flutter test test/app_preview_test.dart --dart-define=QA_SCREENSHOTS=true --update-goldens
void main() {
  setUpAll(() async {
    await loadQaFonts();
    if (!captureVisualQa) return;
    await (FontLoader('PreviewEmoji')..addFont(
          File(
            '/System/Library/Fonts/Apple Color Emoji.ttc',
          ).readAsBytes().then(ByteData.sublistView),
        ))
        .load();
  });

  Future<Map<int, StudentActivityProgress>> progress() async => {
    1: const StudentActivityProgress(
      activityNumber: 1,
      progress: 1,
      isCompleted: true,
    ),
    2: const StudentActivityProgress(
      activityNumber: 2,
      progress: .5,
      isCompleted: false,
    ),
  };
  Widget tabs() => MainTabView(
    participantID: 'preview',
    participantName: 'Aiman',
    loadProgress: progress,
    loadDiscoveries: () async =>
        const StudentDiscoveryResult(items: [], sourceErrors: []),
    loadGroup: () async => 'ABC123',
    loadData: () async => const ActivityDataBundle(
      groupCode: 'ABC123',
      members: [],
      participants: [],
      sessions: [],
      observations: [],
      sensoryRecords: [],
      treasureRecords: [],
      artworks: [],
      discoveries: [],
    ),
  );

  final screens = <String, (Widget Function(), int, String?)>{
    'roles': (() => RoleSelectionView(onSelectRole: (_) {}), 0, null),
    'login': (() => const LoginView(), 0, null),
    'home': (tabs, 0, null),
    'explore': (tabs, 1, null),
    'activities': (tabs, 2, null),
    'discoveries': (tabs, 3, null),
    'profile': (tabs, 4, null),
    'capture': (() => const DiscoveryCaptureScreen(), 0, null),
    'calm': (() => const CalmSoundView(), 0, null),
    'facilitator': (tabs, 0, 'fasilitator'),
    'facilitator_reports': (tabs, 3, 'fasilitator'),
  };
  for (final entry in screens.entries) {
    testWidgets('preview ${entry.key}', (tester) async {
      tester.view.physicalSize = const Size(780, 1688);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final (build, tab, role) = entry.value;
      mainTabIndexNotifier.value = tab;
      addTearDown(() => mainTabIndexNotifier.value = 0);
      final auth = role == null
          ? AuthViewModel(initialize: false)
          : _FacilitatorAuth();
      final theme = AppTheme.lightTheme;
      await tester.pumpWidget(
        ChangeNotifierProvider<AuthViewModel>.value(
          value: auth,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: theme.copyWith(
              textTheme: theme.textTheme.apply(
                fontFamilyFallback: const ['PreviewEmoji'],
              ),
            ),
            home: build(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      if (captureVisualQa) {
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/preview_${entry.key}.png'),
        );
      }
      await tester.pumpWidget(const SizedBox());
      auth.dispose();
    });
  }
}
