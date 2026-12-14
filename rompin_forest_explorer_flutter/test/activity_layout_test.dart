import 'support/visual_qa.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:rompin_forest_explorer/models/nature_walk_state.dart';
import 'package:rompin_forest_explorer/models/treasure_hunt_state.dart';
import 'package:rompin_forest_explorer/models/sensory_activity_models.dart';
import 'package:rompin_forest_explorer/theme/app_theme.dart';
import 'package:rompin_forest_explorer/viewmodels/auth_viewmodel.dart';
import 'package:rompin_forest_explorer/viewmodels/nature_walk_controller.dart';
import 'package:rompin_forest_explorer/viewmodels/treasure_hunt_controller.dart';
import 'package:rompin_forest_explorer/viewmodels/sensory_activity_controller.dart';
import 'package:rompin_forest_explorer/viewmodels/nature_art_controller.dart';
import 'package:rompin_forest_explorer/views/activities/nature_walk_intro_screen.dart';
import 'package:rompin_forest_explorer/views/activities/observation_task_screen.dart';
import 'package:rompin_forest_explorer/views/activities/nature_walk_completion_screen.dart';
import 'package:rompin_forest_explorer/views/activities/sensory_activity_overview_screen.dart';
import 'package:rompin_forest_explorer/views/activities/sensory_station_screen.dart';
import 'package:rompin_forest_explorer/views/activities/sensory_completion_screen.dart';
import 'package:rompin_forest_explorer/views/activities/treasure_hunt_main_screen.dart';
import 'package:rompin_forest_explorer/views/activities/treasure_preview_screen.dart';
import 'package:rompin_forest_explorer/views/activities/treasure_completion_screen.dart';
import 'package:rompin_forest_explorer/views/activities/nature_art_mode_screen.dart';
import 'package:rompin_forest_explorer/views/activities/nature_collage_editor_screen.dart';
import 'package:rompin_forest_explorer/views/activities/physical_craft_screen.dart';
import 'package:rompin_forest_explorer/views/auth/role_selection_view.dart';
import 'package:rompin_forest_explorer/views/auth/login_view.dart';
import 'package:rompin_forest_explorer/views/auth/register_view.dart';
import 'package:rompin_forest_explorer/views/auth/forgot_password_view.dart';
import 'support/activity_fakes.dart';

void main() {
  setUpAll(loadQaFonts);
  final cases =
      <
        String,
        Widget Function(
          NatureWalkController,
          TreasureHuntController,
          SensoryActivityController,
          NatureArtController,
        )
      >{
        'roles': (w, t, s, a) => RoleSelectionView(onSelectRole: (_) {}),
        'login': (w, t, s, a) => LoginView(onSwitchRole: () {}),
        'registration': (w, t, s, a) => const RegisterView(),
        'password reset': (w, t, s, a) => const ForgotPasswordView(),
        'walk intro': (w, t, s, a) => NatureWalkIntroScreen(
          onBack: () {},
          onStart: () {},
          onTabSelected: (_) {},
        ),
        'walk task': (w, t, s, a) => ObservationTaskScreen(
          controller: w,
          onBack: () {},
          onCompleted: () {},
          onTabSelected: (_) {},
        ),
        'walk completion': (w, t, s, a) {
          w.state = NatureWalkState(
            items: w.state.items
                .map((i) => i.copyWith(status: ObservationStatus.completed))
                .toList(),
          );
          return NatureWalkCompletionScreen(
            controller: w,
            onBack: () {},
            onFinish: () async {},
            onDiscoveries: () {},
            onTabSelected: (_) {},
          );
        },
        'sensory overview': (w, t, s, a) => SensoryActivityOverviewScreen(
          controller: s,
          onBack: () {},
          onStart: () {},
          onSkipAll: () async {},
          onTabSelected: (_) {},
        ),
        for (var station = 0; station < 4; station++)
          'sensory station $station': (w, t, s, a) {
            s.openStation(station);
            return SensoryStationScreen(
              controller: s,
              onBack: () {},
              onProcessed: () {},
              onTabSelected: (_) {},
            );
          },
        'sensory completion': (w, t, s, a) {
          s.state = SensoryActivityState(
            stations: s.state.stations
                .map((r) => r.copyWith(status: SensoryStationStatus.skipped))
                .toList(),
          );
          return SensoryCompletionScreen(
            controller: s,
            onBack: () {},
            onFinish: () async {},
            onTabSelected: (_) {},
          );
        },
        'treasure main': (w, t, s, a) => TreasureHuntMainScreen(
          controller: t,
          onBack: () {},
          onPreview: () {},
          onSkip: () async {},
          onTabSelected: (_) {},
        ),
        'treasure missing preview': (w, t, s, a) => TreasurePreviewScreen(
          controller: t,
          onBack: () {},
          onSaved: () {},
          onSkip: () async {},
          onTabSelected: (_) {},
        ),
        'treasure completion': (w, t, s, a) {
          t.state = TreasureHuntState(
            items: t.state.items
                .map((i) => i.copyWith(status: TreasureStatus.skipped))
                .toList(),
          );
          return TreasureCompletionScreen(
            controller: t,
            onBack: () {},
            onFinish: () async {},
            onTabSelected: (_) {},
          );
        },
        'art mode': (w, t, s, a) => NatureArtModeScreen(
          onBack: () {},
          onDigital: () {},
          onPhysical: () {},
          onTabSelected: (_) {},
        ),
        'art editor': (w, t, s, a) {
          a.addSticker('⭐');
          return NatureCollageEditorScreen(
            controller: a,
            onBack: () {},
            onSaved: () {},
            onTabSelected: (_) {},
          );
        },
        'physical craft': (w, t, s, a) => PhysicalCraftScreen(
          controller: a,
          onBack: () {},
          onSaved: () {},
          onTabSelected: (_) {},
        ),
      };
  for (final size in [
    const Size(320, 568),
    const Size(844, 390),
    const Size(768, 1024),
  ]) {
    for (final entry in cases.entries) {
      testWidgets('${entry.key} fits $size at large text', (tester) async {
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
        final auth = AuthViewModel(initialize: false)..selectedRole = 'pelajar';
        final walk = NatureWalkController(
          participantId: 'test',
          participantName: 'Peserta',
          repository: MemoryWalk(),
        )..isLoading = false;
        final treasure = TreasureHuntController(
          participantId: 'test',
          participantName: 'Peserta',
          repository: MemoryTreasure(),
        )..isLoading = false;
        final sensory = SensoryActivityController(
          participantId: 'test',
          participantName: 'Peserta',
          repository: MemorySensory(),
          audioRecorder: QuietRecorder(),
          audioPlayer: QuietPlayer(),
        )..isLoading = false;
        final art = NatureArtController(
          participantId: 'test',
          participantName: 'Peserta',
          repository: MemoryArt(),
        )..loading = false;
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
              home: entry.value(walk, treasure, sensory, art),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        if (size == const Size(320, 568)) {
          await captureQaScreen(tester, entry.key);
        }
        final scrollers = find.byType(SingleChildScrollView);
        if (scrollers.evaluate().isNotEmpty) {
          for (var i = 0; i < 8; i++) {
            await tester.drag(scrollers.first, const Offset(0, -300));
            await tester.pump();
            expect(tester.takeException(), isNull);
          }
        }
        await tester.pumpWidget(const SizedBox());
        walk.dispose();
        treasure.dispose();
        sensory.dispose();
        art.dispose();
        auth.dispose();
        await tester.pump();
      });
    }
  }
}
