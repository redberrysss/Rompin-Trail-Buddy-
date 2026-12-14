import 'package:flutter/material.dart';

import '../../../models/nature_walk_state.dart';
import '../../../theme/app_theme.dart';

class NatureWalkBackButton extends StatelessWidget {
  const NatureWalkBackButton({super.key, required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(22),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 15, vertical: 11),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.chevron_left, color: AppTheme.darkGreen),
              SizedBox(width: 3),
              Text(
                'Kembali',
                style: TextStyle(
                  color: AppTheme.darkGreen,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class NatureWalkActionButton extends StatelessWidget {
  const NatureWalkActionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.onPressed,
    this.loading = false,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 56,
    child: FilledButton.icon(
      onPressed: loading ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: color,
        disabledBackgroundColor: color.withValues(alpha: 0.55),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      icon: loading
          ? const SizedBox.square(
              dimension: 21,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: Colors.white,
              ),
            )
          : Icon(icon, color: Colors.white),
      label: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          maxLines: 1,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ),
    ),
  );
}

class ActivityStepCard extends StatelessWidget {
  const ActivityStepCard({
    super.key,
    required this.step,
    required this.icon,
    required this.title,
    required this.description,
  });

  final int step;
  final String icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFFFFFBF2), Color(0xFFF0FAF4)],
      ),
      borderRadius: BorderRadius.circular(28),
      border: Border.all(color: const Color(0xFFE4F0E6)),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.06),
          blurRadius: 16,
          offset: const Offset(0, 7),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          decoration: BoxDecoration(
            color: const Color(0xFFDDF4E8),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            'Langkah $step daripada 4',
            style: const TextStyle(
              color: AppTheme.darkGreen,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 22),
        LayoutBuilder(
          builder: (context, constraints) {
            final vertical =
                constraints.maxWidth < 330 ||
                MediaQuery.textScalerOf(context).scale(1) > 1.2;
            final illustration = Container(
              width: 72,
              height: 72,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: Color(0xFFFFF1D8),
                shape: BoxShape.circle,
              ),
              child: Text(icon, style: const TextStyle(fontSize: 36)),
            );
            final copy = Column(
              crossAxisAlignment: vertical
                  ? CrossAxisAlignment.center
                  : CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  textAlign: vertical ? TextAlign.center : TextAlign.start,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.darkGreen,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  description,
                  textAlign: vertical ? TextAlign.center : TextAlign.start,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.4,
                    color: AppTheme.secondaryText,
                  ),
                ),
              ],
            );
            if (vertical) {
              return SizedBox(
                width: double.infinity,
                child: Column(
                  children: [illustration, const SizedBox(height: 14), copy],
                ),
              );
            }
            return Row(
              children: [
                illustration,
                const SizedBox(width: 18),
                Expanded(child: copy),
              ],
            );
          },
        ),
      ],
    ),
  );
}

class ActivityProgressCard extends StatelessWidget {
  const ActivityProgressCard({super.key, required this.state});
  final NatureWalkState state;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 14),
      ],
    ),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${state.processedCount} daripada ${state.items.length} selesai',
                maxLines: 1,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppTheme.darkGreen,
                ),
              ),
            ),
            const SizedBox(width: 8),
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
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: state.progress,
            minHeight: 10,
            backgroundColor: const Color(0xFFDDF4E8),
            valueColor: const AlwaysStoppedAnimation(AppTheme.emerald),
          ),
        ),
      ],
    ),
  );
}

class ObservationObjectCard extends StatelessWidget {
  const ObservationObjectCard({super.key, required this.item});
  final NatureWalkItem item;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(28),
      border: Border.all(color: const Color(0xFFF2DFC0)),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.06),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ],
    ),
    child: Column(
      children: [
        Container(
          width: 96,
          height: 96,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: Color(0xFFFFF2DC),
            shape: BoxShape.circle,
          ),
          child: Text(item.icon, style: const TextStyle(fontSize: 50)),
        ),
        const SizedBox(height: 16),
        Text(
          item.name,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w800,
            color: AppTheme.darkGreen,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          item.instruction,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppTheme.secondaryText),
        ),
      ],
    ),
  );
}
