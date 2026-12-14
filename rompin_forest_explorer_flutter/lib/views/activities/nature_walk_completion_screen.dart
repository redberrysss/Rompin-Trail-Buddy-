import 'package:flutter/material.dart';

import '../../models/nature_walk_state.dart';
import '../../theme/app_theme.dart';
import '../../viewmodels/nature_walk_controller.dart';
import '../main_tab_view.dart';
import 'widgets/nature_walk_widgets.dart';

class NatureWalkCompletionScreen extends StatelessWidget {
  const NatureWalkCompletionScreen({
    super.key,
    required this.controller,
    required this.onBack,
    required this.onFinish,
    required this.onDiscoveries,
    required this.onTabSelected,
  });

  final NatureWalkController controller;
  final VoidCallback onBack;
  final Future<void> Function() onFinish;
  final VoidCallback onDiscoveries;
  final ValueChanged<int> onTabSelected;

  void _openImage(BuildContext context, NatureWalkItem item) {
    if ((item.imageUrl ?? '').isEmpty) return;
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Image.network(
            item.imageUrl!,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Padding(
              padding: EdgeInsets.all(24),
              child: Text('Gambar tidak dapat dimuatkan. Semak sambungan.'),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.creamBackground,
    body: SafeArea(
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 34),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                children: [
                  NatureWalkBackButton(onPressed: onBack),
                  const SizedBox(height: 28),
                  Container(
                    width: 120,
                    height: 120,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: AppTheme.primaryGradient,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.emerald.withValues(alpha: .28),
                          blurRadius: 22,
                          offset: const Offset(0, 9),
                        ),
                      ],
                    ),
                    child: const Text('🎉', style: TextStyle(fontSize: 58)),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Tahniah!',
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.darkGreen,
                    ),
                  ),
                  const SizedBox(height: 7),
                  const Text(
                    'Anda telah lengkapkan Nature Walk!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      color: AppTheme.secondaryText,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: .06),
                          blurRadius: 16,
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            _Stat(
                              value: controller.state.completedCount,
                              label: 'Dikesan',
                              color: AppTheme.emerald,
                            ),
                            _Stat(
                              value: controller.state.skippedCount,
                              label: 'Dilangkau',
                              color: AppTheme.secondaryText,
                            ),
                            _Stat(
                              value: controller.state.items.length,
                              label: 'Jumlah',
                              color: AppTheme.darkGreen,
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        SizedBox(
                          height:
                              148 +
                              (MediaQuery.textScalerOf(context).scale(1) - 1)
                                      .clamp(0, 3) *
                                  120,
                          child: ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 18),
                            scrollDirection: Axis.horizontal,
                            itemCount: controller.state.items.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 11),
                            itemBuilder: (context, index) {
                              final item = controller.state.items[index];
                              return _ItemSummary(
                                item: item,
                                onTap: () => _openImage(context, item),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (controller.errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      controller.errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppTheme.gentleCoral),
                    ),
                  ],
                  const SizedBox(height: 20),
                  NatureWalkActionButton(
                    label: controller.state.completedAt == null
                        ? 'Simpan & Selesai'
                        : 'Kembali ke Aktiviti',
                    icon: Icons.check_circle,
                    color: AppTheme.forestGreen,
                    loading: controller.isBusy,
                    onPressed: controller.isBusy ? null : onFinish,
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: onDiscoveries,
                    icon: const Icon(Icons.star_outline),
                    label: const Text('Lihat Penemuan'),
                  ),
                  SizedBox(height: 24 + MediaQuery.paddingOf(context).bottom),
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

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, required this.color});
  final int value;
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Text(
          '$value',
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
        Text(
          label,
          maxLines: 1,
          style: const TextStyle(fontSize: 12, color: AppTheme.secondaryText),
        ),
      ],
    ),
  );
}

class _ItemSummary extends StatelessWidget {
  const _ItemSummary({required this.item, required this.onTap});
  final NatureWalkItem item;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final camera = item.completionMethod == 'camera';
    final manual = item.completionMethod == 'manual';
    return SizedBox(
      width: 112,
      child: Material(
        color: const Color(0xFFFFFBF2),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: camera ? onTap : null,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(item.icon, style: const TextStyle(fontSize: 34)),
                const SizedBox(height: 7),
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.darkGreen,
                  ),
                ),
                const SizedBox(height: 7),
                Icon(
                  camera
                      ? Icons.camera_alt
                      : manual
                      ? Icons.touch_app
                      : Icons.skip_next,
                  size: 19,
                  color: item.status == ObservationStatus.skipped
                      ? AppTheme.secondaryText
                      : AppTheme.successGreen,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
