import 'package:flutter/material.dart';
import '../../models/treasure_hunt_state.dart';
import '../../theme/app_theme.dart';
import '../../viewmodels/treasure_hunt_controller.dart';
import '../main_tab_view.dart';
import 'widgets/treasure_widgets.dart';

class TreasureCompletionScreen extends StatelessWidget {
  const TreasureCompletionScreen({
    super.key,
    required this.controller,
    required this.onBack,
    required this.onFinish,
    required this.onTabSelected,
  });
  final TreasureHuntController controller;
  final VoidCallback onBack;
  final Future<void> Function() onFinish;
  final ValueChanged<int> onTabSelected;

  Widget _row(TreasureItem item) => ListTile(
    leading: item.imageUrl?.isNotEmpty == true
        ? ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.network(
              item.imageUrl!,
              cacheWidth: 200,
              width: 52,
              height: 52,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Text(item.icon),
            ),
          )
        : CircleAvatar(child: Text(item.icon)),
    title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.w800)),
    subtitle: Text(
      item.status == TreasureStatus.completed ? 'Dijumpai' : 'Dilangkau',
    ),
    trailing: Icon(
      item.status == TreasureStatus.completed
          ? Icons.check_circle
          : Icons.skip_next,
      color: item.status == TreasureStatus.completed
          ? AppTheme.emerald
          : AppTheme.secondaryText,
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.creamBackground,
    body: SafeArea(
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 34),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Column(
                  children: [
                    TreasureBackButton(onPressed: onBack),
                    const Text('🎉', style: TextStyle(fontSize: 78)),
                    const Text(
                      'Tahniah!',
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.darkGreen,
                      ),
                    ),
                    const Text(
                      'Nature Treasure Hunt selesai.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 19,
                        color: AppTheme.secondaryText,
                      ),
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
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _Stat(
                                '${controller.state.completedCount}',
                                'Ditemui',
                                AppTheme.emerald,
                              ),
                              _Stat(
                                '${controller.state.skippedCount}',
                                'Dilangkau',
                                AppTheme.secondaryText,
                              ),
                              const _Stat('5', 'Jumlah', AppTheme.darkGreen),
                            ],
                          ),
                          const Divider(height: 30),
                          ...controller.state.items.map(_row),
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
                    SizedBox(
                      width: double.infinity,
                      height: 60,
                      child: FilledButton.icon(
                        onPressed: controller.isBusy ? null : onFinish,
                        icon: const Icon(Icons.check_circle),
                        label: const Text('Simpan & Selesai'),
                      ),
                    ),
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

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label, this.color);
  final String value, label;
  final Color color;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
        Text(label, style: const TextStyle(color: AppTheme.secondaryText)),
      ],
    ),
  );
}
