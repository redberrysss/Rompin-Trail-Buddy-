import 'package:flutter/material.dart';
import '../../models/sensory_activity_models.dart';
import '../../theme/app_theme.dart';
import '../../viewmodels/sensory_activity_controller.dart';
import '../main_tab_view.dart';
import 'widgets/sensory_widgets.dart';

class SensoryActivityOverviewScreen extends StatelessWidget {
  const SensoryActivityOverviewScreen({
    super.key,
    required this.controller,
    required this.onBack,
    required this.onStart,
    required this.onSkipAll,
    required this.onTabSelected,
  });
  final SensoryActivityController controller;
  final VoidCallback onBack, onStart;
  final Future<void> Function() onSkipAll;
  final ValueChanged<int> onTabSelected;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.creamBackground,
    body: SafeArea(
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 30),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                children: [
                  SensoryBackButton(onPressed: onBack),
                  const SizedBox(height: 14),
                  if (controller.isLoading) ...[
                    const LinearProgressIndicator(minHeight: 3),
                    const SizedBox(height: 8),
                    const Text(
                      'Memuat kemajuan tersimpan…',
                      style: TextStyle(color: AppTheme.secondaryText),
                    ),
                    const SizedBox(height: 10),
                  ],
                  SensoryProgressCard(state: controller.state),
                  const SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFF7E8), Color(0xFFEAF8EF)],
                      ),
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: const Column(
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Chip(label: Text('Langkah 1')),
                        ),
                        Text('🌉', style: TextStyle(fontSize: 54)),
                        Text(
                          'Aktiviti 2: Aktiviti\nSensori Alam',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.darkGreen,
                          ),
                        ),
                        SizedBox(height: 10),
                        Text(
                          'Jambatan Gantung – Merangsang perkembangan sensori melalui 4 stesen: melihat, mendengar, menyentuh, dan menghidu.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            height: 1.45,
                            color: AppTheme.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(26),
                    ),
                    child: Column(
                      children: List.generate(4, (i) {
                        final c = SensoryStationConfig.all[i];
                        final r = controller.state.stations[i];
                        return Material(
                          type: MaterialType.transparency,
                          child: ListTile(
                            minTileHeight: 64,
                            onTap: controller.isLoading
                                ? null
                                : () {
                                    controller.openStation(i);
                                    onStart();
                                  },
                            leading: CircleAvatar(
                              backgroundColor: const Color(0xFFDDF4E8),
                              child: Text(c.icon),
                            ),
                            title: Text(
                              'Stesen ${i + 1}: ${c.name}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppTheme.darkGreen,
                              ),
                            ),
                            trailing: Icon(
                              r.status == SensoryStationStatus.completed
                                  ? Icons.check_circle
                                  : r.status == SensoryStationStatus.skipped
                                  ? Icons.skip_next
                                  : Icons.chevron_right,
                              color: r.status == SensoryStationStatus.completed
                                  ? AppTheme.emerald
                                  : AppTheme.secondaryText,
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(height: 18),
                  RoundedButton(
                    text: controller.state.processedCount == 0
                        ? 'Mula Aktiviti Sensori'
                        : 'Sambung Aktiviti Sensori',
                    icon: Icons.play_arrow,
                    height: 58,
                    isEnabled: !controller.isBusy && !controller.isLoading,
                    isLoading: controller.isBusy || controller.isLoading,
                    onPressed: onStart,
                  ),
                  const SizedBox(height: 10),
                  SecondaryButton(
                    text: 'Langkau Aktiviti',
                    icon: Icons.skip_next,
                    height: 54,
                    isEnabled: !controller.isBusy && !controller.isLoading,
                    onPressed: onSkipAll,
                  ),
                  if (controller.errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      controller.errorMessage!,
                      style: const TextStyle(color: AppTheme.error),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: controller.isLoading
                          ? null
                          : controller.initialize,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Cuba Lagi'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    ),
    bottomNavigationBar: AppBottomNavigationBar(
      isFacilitator: false,
      currentIndex: 2,
      onSelected: onTabSelected,
    ),
  );
}
