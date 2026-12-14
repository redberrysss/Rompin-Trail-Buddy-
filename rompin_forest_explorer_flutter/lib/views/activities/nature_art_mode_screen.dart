import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../main_tab_view.dart';

class NatureArtModeScreen extends StatelessWidget {
  const NatureArtModeScreen({
    super.key,
    required this.onBack,
    required this.onDigital,
    required this.onPhysical,
    required this.onTabSelected,
  });
  final VoidCallback onBack, onDigital, onPhysical;
  final ValueChanged<int> onTabSelected;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.creamBackground,
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton.filledTonal(
                    onPressed: onBack,
                    icon: const Icon(Icons.chevron_left),
                    style: IconButton.styleFrom(backgroundColor: Colors.white),
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  width: 110,
                  height: 110,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: Color(0xFFDDF4E8),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.palette,
                    size: 60,
                    color: AppTheme.emerald,
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Pilih Mod Seni',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppTheme.emerald,
                  ),
                ),
                const SizedBox(height: 7),
                const Text(
                  'Aktiviti 4: Seni Alam Semula Jadi',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.darkGreen,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Menggalakkan kreativiti dan motor halus.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.secondaryText),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  height: 72,
                  child: FilledButton.icon(
                    onPressed: onDigital,
                    icon: const Icon(Icons.layers),
                    label: const Text(
                      'Digital - Kolaj Alam',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 72,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.softBlue,
                    ),
                    onPressed: onPhysical,
                    icon: const Icon(Icons.camera_alt),
                    label: const Text(
                      'Fizikal - Hasil Kraf',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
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
