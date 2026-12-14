import 'package:flutter/material.dart';

import '../../models/sensory_activity_models.dart';
import '../../theme/app_theme.dart';
import '../../viewmodels/sensory_activity_controller.dart';
import '../main_tab_view.dart';
import 'widgets/sensory_widgets.dart';

class SensoryCompletionScreen extends StatelessWidget {
  const SensoryCompletionScreen({
    super.key,
    required this.controller,
    required this.onBack,
    required this.onFinish,
    required this.onTabSelected,
  });

  final SensoryActivityController controller;
  final VoidCallback onBack;
  final Future<void> Function() onFinish;
  final ValueChanged<int> onTabSelected;

  String _summary(SensoryStationResponse response) {
    if (response.status == SensoryStationStatus.skipped) return 'Dilangkau';
    final parts = [
      ...response.selectedOptions,
      ...response.selectedSecondaryOptions,
      if (response.reaction != null) response.reaction!,
      if (response.feeling != null) response.feeling!,
    ];
    return parts.join(' · ');
  }

  Widget _stationRow(int index) {
    final config = SensoryStationConfig.all[index];
    final response = controller.state.stations[index];
    final completed = response.status == SensoryStationStatus.completed;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 5),
      leading: CircleAvatar(
        backgroundColor: const Color(0xFFDDF4E8),
        child: Text(config.icon),
      ),
      title: Text(
        config.title,
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
      subtitle: Text(
        _summary(response),
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Wrap(
        spacing: 4,
        children: [
          if (response.imageUrl?.isNotEmpty == true)
            const Icon(Icons.camera_alt, size: 18),
          if (response.audioUrl?.isNotEmpty == true)
            const Icon(Icons.mic, size: 18),
          Icon(
            completed ? Icons.check_circle : Icons.skip_next,
            color: completed ? AppTheme.emerald : AppTheme.secondaryText,
          ),
        ],
      ),
    );
  }

  Widget _content() => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 680),
      child: Column(
        children: [
          SensoryBackButton(onPressed: onBack),
          const SizedBox(height: 20),
          Container(
            width: 116,
            height: 116,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFDDF4E8),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppTheme.emerald.withValues(alpha: .2),
                  blurRadius: 22,
                ),
              ],
            ),
            child: const Text('🎉', style: TextStyle(fontSize: 56)),
          ),
          const SizedBox(height: 18),
          const Text(
            'Tahniah!',
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w900,
              color: AppTheme.darkGreen,
            ),
          ),
          const Text(
            'Aktiviti Sensori selesai.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppTheme.darkGreen,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Kamu telah melawat semua 4 stesen sensori. Bagus!',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppTheme.secondaryText),
          ),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(26),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ringkasan Stesen',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.darkGreen,
                  ),
                ),
                const SizedBox(height: 10),
                ...List.generate(4, _stationRow),
              ],
            ),
          ),
          if (controller.errorMessage != null) ...[
            const SizedBox(height: 12),
            Text(
              controller.errorMessage!,
              style: const TextStyle(color: AppTheme.error),
            ),
          ],
          const SizedBox(height: 18),
          RoundedButton(
            text: 'Simpan & Selesai',
            icon: Icons.check_circle,
            height: 60,
            isLoading: controller.isBusy,
            onPressed: controller.isBusy ? null : onFinish,
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.creamBackground,
    body: SafeArea(
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 34),
          child: _content(),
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
