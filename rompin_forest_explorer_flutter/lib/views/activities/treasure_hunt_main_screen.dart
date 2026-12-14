import 'package:flutter/material.dart';
import 'widgets/permission_recovery.dart';
import '../../models/treasure_hunt_state.dart';
import '../../theme/app_theme.dart';
import '../../viewmodels/treasure_hunt_controller.dart';
import '../main_tab_view.dart';
import 'widgets/treasure_widgets.dart';

class TreasureHuntMainScreen extends StatelessWidget {
  const TreasureHuntMainScreen({
    super.key,
    required this.controller,
    required this.onBack,
    required this.onPreview,
    required this.onSkip,
    required this.onTabSelected,
  });
  final TreasureHuntController controller;
  final VoidCallback onBack, onPreview;
  final Future<void> Function() onSkip;
  final ValueChanged<int> onTabSelected;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.creamBackground,
    body: SafeArea(
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final active = controller.currentItem;
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 34),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Column(
                  children: [
                    TreasureBackButton(onPressed: onBack),
                    const SizedBox(height: 18),
                    if (controller.isLoading) ...[
                      const LinearProgressIndicator(minHeight: 3),
                      const SizedBox(height: 8),
                      const Text(
                        'Memuat kemajuan tersimpan…',
                        style: TextStyle(color: AppTheme.secondaryText),
                      ),
                      const SizedBox(height: 10),
                    ],
                    const Text(
                      'Aktiviti 3: Nature Treasure Hunt',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.darkGreen,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Meningkatkan kemahiran penyelesaian masalah dan perhatian.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppTheme.secondaryText),
                    ),
                    const SizedBox(height: 18),
                    TreasureProgressCard(state: controller.state),
                    const SizedBox(height: 18),
                    if (active != null) _CurrentCard(item: active),
                    if (active != null) ...[
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        height: 58,
                        child: FilledButton.icon(
                          onPressed: controller.isBusy || controller.isLoading
                              ? null
                              : () async {
                                  if (await controller.takePhoto()) onPreview();
                                },
                          icon: const Icon(Icons.camera_alt),
                          label: const Text('Ambil Gambar'),
                        ),
                      ),
                      const SizedBox(height: 9),
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: OutlinedButton.icon(
                          onPressed: controller.isBusy || controller.isLoading
                              ? null
                              : onSkip,
                          icon: const Icon(Icons.skip_next),
                          label: const Text('Langkau'),
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Senarai Harta Karun',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.darkGreen,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...controller.state.items.map(
                      (item) => _TreasureRow(
                        item: item,
                        active: item.id == active?.id,
                      ),
                    ),
                    PermissionRecovery(message: controller.errorMessage),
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
          );
        },
      ),
    ),
    bottomNavigationBar: AppBottomNavigationBar(
      isFacilitator: false,
      currentIndex: 2,
      onSelected: onTabSelected,
    ),
  );
}

class _CurrentCard extends StatelessWidget {
  const _CurrentCard({required this.item});
  final TreasureItem item;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFFFFF3DF), Color(0xFFEAF8EF)],
      ),
      borderRadius: BorderRadius.circular(28),
      boxShadow: [
        BoxShadow(color: Colors.black.withValues(alpha: .05), blurRadius: 14),
      ],
    ),
    child: Column(
      children: [
        Chip(label: Text('Item ${item.order} daripada 5')),
        Text(item.icon, style: const TextStyle(fontSize: 62)),
        const SizedBox(height: 8),
        Text(
          item.name,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w900,
            color: AppTheme.darkGreen,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          item.instruction,
          textAlign: TextAlign.center,
          style: const TextStyle(height: 1.4, color: AppTheme.secondaryText),
        ),
      ],
    ),
  );
}

class _TreasureRow extends StatelessWidget {
  const _TreasureRow({required this.item, required this.active});
  final TreasureItem item;
  final bool active;
  @override
  Widget build(BuildContext context) {
    final completed = item.status == TreasureStatus.completed,
        skipped = item.status == TreasureStatus.skipped;
    final label = completed
        ? 'Dijumpai'
        : skipped
        ? 'Dilangkau'
        : active
        ? 'Aktif'
        : 'Menunggu';
    final color = completed
        ? AppTheme.emerald
        : active
        ? AppTheme.softOrange
        : AppTheme.secondaryText;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: active
              ? AppTheme.softOrange
              : completed
              ? AppTheme.emerald.withValues(alpha: .4)
              : Colors.black12,
          width: active ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          Text(item.icon, style: const TextStyle(fontSize: 30)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppTheme.darkGreen,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  item.instruction,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.secondaryText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            children: [
              Icon(
                completed
                    ? Icons.check_circle
                    : skipped
                    ? Icons.skip_next
                    : active
                    ? Icons.search
                    : Icons.schedule,
                size: 18,
                color: color,
              ),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
