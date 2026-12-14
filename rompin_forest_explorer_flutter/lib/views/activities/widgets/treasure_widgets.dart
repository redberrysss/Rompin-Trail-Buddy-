import 'package:flutter/material.dart';
import '../../../models/treasure_hunt_state.dart';
import '../../../theme/app_theme.dart';

class TreasureProgressCard extends StatelessWidget {
  const TreasureProgressCard({super.key, required this.state});
  final TreasureHuntState state;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(color: Colors.black.withValues(alpha: .05), blurRadius: 14),
      ],
    ),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${state.processedCount} daripada 5 selesai',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppTheme.darkGreen,
                ),
              ),
            ),
            Text(
              '${state.percentage}%',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: AppTheme.forestGreen,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: state.processedCount / 5,
            minHeight: 10,
            backgroundColor: const Color(0xFFDDF4E8),
            color: AppTheme.emerald,
          ),
        ),
      ],
    ),
  );
}

class TreasureBackButton extends StatelessWidget {
  const TreasureBackButton({super.key, required this.onPressed});
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: TextButton.icon(
      style: TextButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.darkGreen,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      ),
      onPressed: onPressed,
      icon: const Icon(Icons.chevron_left),
      label: const Text(
        'Kembali',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
  );
}
