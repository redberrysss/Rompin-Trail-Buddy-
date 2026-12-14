import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../theme/forest_art.dart';

class RoleSelectionView extends StatelessWidget {
  const RoleSelectionView({super.key, required this.onSelectRole});

  final void Function(String role) onSelectRole;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.creamBackground,
      body: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: Column(
            children: [
              SizedBox(
                height: (constraints.maxHeight * .36).clamp(150, 340),
                width: double.infinity,
                child: const ForestScene(),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Rompin Forest Explorer',
                          style: TextStyle(
                            fontSize: 32,
                            height: 1.12,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.darkGreen,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Siapa anda?',
                          style: TextStyle(
                            fontSize: 18,
                            color: AppTheme.secondaryText,
                          ),
                        ),
                        const SizedBox(height: 24),
                        _RoleCard(
                          label: 'Peserta',
                          subtitle: 'Teroka alam dan lengkapkan aktiviti',
                          icon: Icons.hiking_rounded,
                          filled: true,
                          onTap: () => onSelectRole('pelajar'),
                        ),
                        const SizedBox(height: 14),
                        _RoleCard(
                          label: 'Fasilitator',
                          subtitle: 'Urus peserta dan lihat kemajuan',
                          icon: Icons.groups_rounded,
                          filled: false,
                          onTap: () => onSelectRole('fasilitator'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.filled,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final IconData icon;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = filled ? Colors.white : AppTheme.darkGreen;
    return Semantics(
      button: true,
      child: Material(
        color: filled ? AppTheme.forestGreen : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusCard),
          side: filled
              ? BorderSide.none
              : const BorderSide(color: Color(0xFFC9D6CC), width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Icon(icon, color: foreground, size: 38),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          color: foreground,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 15,
                          color: filled
                              ? const Color(0xFFE2F3E9)
                              : AppTheme.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.arrow_forward_rounded, color: foreground),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
