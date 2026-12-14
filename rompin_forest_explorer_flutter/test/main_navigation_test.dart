import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:rompin_forest_explorer/models/student_discovery.dart';
import 'package:rompin_forest_explorer/services/activity_data_service.dart';
import 'package:rompin_forest_explorer/theme/app_theme.dart';
import 'package:rompin_forest_explorer/viewmodels/auth_viewmodel.dart';
import 'package:rompin_forest_explorer/views/main_tab_view.dart';

class RoleAuth extends AuthViewModel {
  RoleAuth(this.facilitator) : super(initialize: false);
  final bool facilitator;
  @override
  bool get isFasilitator => facilitator;
}

void main() {
  for (final facilitator in [false, true]) {
    testWidgets(
      'all five ${facilitator ? 'facilitator' : 'participant'} tabs retain navigation',
      (tester) async {
        final auth = RoleAuth(facilitator);
        mainTabIndexNotifier.value = 0;
        await tester.pumpWidget(
          ChangeNotifierProvider<AuthViewModel>.value(
            value: auth,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: MainTabView(
                participantID: 'test',
                participantName: 'Peserta',
                loadData: () async => const ActivityDataBundle(
                  groupCode: null,
                  members: [],
                  participants: [],
                  sessions: [],
                  observations: [],
                  sensoryRecords: [],
                  treasureRecords: [],
                  artworks: [],
                  discoveries: [],
                ),
                loadProgress: () async => {},
                loadDiscoveries: () async =>
                    const StudentDiscoveryResult(items: [], sourceErrors: []),
                loadGroup: () async => null,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final labels = facilitator
            ? ['Laman', 'Pelajar', 'Aktiviti', 'Laporan', 'Profil']
            : ['Laman', 'Teroka', 'Aktiviti', 'Penemuan', 'Profil'];
        for (var i = 0; i < 5; i++) {
          await tester.tap(
            find.descendant(
              of: find.byType(AppBottomNavigationBar),
              matching: find.text(labels[i]),
            ),
          );
          await tester.pumpAndSettle();
          expect(mainTabIndexNotifier.value, i);
          expect(tester.takeException(), isNull);
        }
        await tester.pumpWidget(const SizedBox());
        auth.dispose();
        mainTabIndexNotifier.value = 0;
      },
    );
  }
}
