import 'package:flutter/material.dart';
import '../../../models/sensory_activity_models.dart';
import '../../../theme/app_theme.dart';

class SensoryProgressCard extends StatelessWidget {
  const SensoryProgressCard({super.key, required this.state});
  final SensoryActivityState state;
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
                '${state.processedCount} daripada 4 selesai',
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
            value: state.processedCount / 4,
            minHeight: 10,
            backgroundColor: const Color(0xFFDDF4E8),
            color: AppTheme.emerald,
          ),
        ),
      ],
    ),
  );
}

class SensoryBackButton extends StatelessWidget {
  const SensoryBackButton({super.key, required this.onPressed});
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: IconButton.filledTonal(
      onPressed: onPressed,
      icon: const Icon(Icons.chevron_left),
      style: IconButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.darkGreen,
        minimumSize: const Size(52, 52),
      ),
    ),
  );
}

class SensoryChoice extends StatelessWidget {
  const SensoryChoice({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.orange = false,
  });
  final String label;
  final bool selected, orange;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final accent = orange ? const Color(0xFF995017) : AppTheme.emerald;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? accent : accent.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            curve: Curves.easeOut,
            constraints: const BoxConstraints(minHeight: 50),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              border: Border.all(
                color: selected ? accent : accent.withValues(alpha: .45),
                width: selected ? 2 : 1,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : AppTheme.darkGreen,
                    ),
                  ),
                ),
                if (selected) ...[
                  const SizedBox(width: 8),
                  const Icon(Icons.check_circle, size: 20, color: Colors.white),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class FeelingPicker extends StatelessWidget {
  const FeelingPicker({
    super.key,
    required this.value,
    required this.onChanged,
  });
  final String? value;
  final ValueChanged<String> onChanged;
  static const values = {
    '😊': 'Gembira',
    '😌': 'Tenang',
    '🤔': 'Tidak Pasti',
    '😰': 'Tidak Selesa',
    '😴': 'Perlukan Rehat',
  };
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 10,
    runSpacing: 10,
    children: values.entries.map((e) {
      final selected = value == e.value;
      return SizedBox(
        width: MediaQuery.sizeOf(context).width < 370 ? 135 : 150,
        child: InkWell(
          onTap: () => onChanged(e.value),
          borderRadius: BorderRadius.circular(18),
          child: Container(
            constraints: const BoxConstraints(minHeight: 74),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: selected ? const Color(0xFFDDF4E8) : Colors.white,
              border: Border.all(
                color: selected ? AppTheme.emerald : Colors.black12,
                width: selected ? 2 : 1,
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .04),
                  blurRadius: 8,
                ),
              ],
            ),
            child: Row(
              children: [
                Text(e.key, style: const TextStyle(fontSize: 25)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    e.value,
                    maxLines: 2,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: selected
                          ? AppTheme.darkGreen
                          : AppTheme.secondaryText,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }).toList(),
  );
}

class SensorySection extends StatelessWidget {
  const SensorySection({super.key, required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(color: Colors.black.withValues(alpha: .05), blurRadius: 14),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppTheme.darkGreen,
          ),
        ),
        const SizedBox(height: 14),
        child,
      ],
    ),
  );
}
