import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../main_tab_view.dart';
import 'widgets/nature_walk_widgets.dart';

class NatureWalkIntroScreen extends StatefulWidget {
  const NatureWalkIntroScreen({
    super.key,
    required this.onBack,
    required this.onStart,
    required this.onTabSelected,
  });

  final VoidCallback onBack;
  final VoidCallback onStart;
  final ValueChanged<int> onTabSelected;

  @override
  State<NatureWalkIntroScreen> createState() => _NatureWalkIntroScreenState();
}

class _NatureWalkIntroScreenState extends State<NatureWalkIntroScreen> {
  final PageController _controller = PageController();
  int _page = 0;

  static const _steps = [
    ('🚶', 'Berjalan dalam Kumpulan', 'Peserta berjalan dalam kumpulan kecil.'),
    (
      '🍃',
      'Perhatikan Sekitar',
      'Fasilitator menunjukkan tumbuhan dan haiwan yang dijumpai.',
    ),
    (
      '📷',
      'Ambil Gambar',
      'Peserta mengambil gambar atau menandakan objek yang dilihat.',
    ),
    (
      '📋',
      'Lengkapkan Pemerhatian',
      'Peserta melengkapkan lembaran pemerhatian digital.',
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _move(int page) => _controller.animateToPage(
    page,
    duration: const Duration(milliseconds: 300),
    curve: Curves.easeOutCubic,
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.creamBackground,
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                children: [
                  NatureWalkBackButton(onPressed: widget.onBack),
                  const SizedBox(height: 22),
                  Container(
                    width: 76,
                    height: 76,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: Color(0xFFDDF4E8),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.eco_rounded,
                      size: 44,
                      color: AppTheme.forestGreen,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Aktiviti 1: Nature Walk –\nJelajah Hutan',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 26,
                      height: 1.18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.darkGreen,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Meningkatkan kemahiran pemerhatian dan\neksplorasi.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.4,
                      color: AppTheme.secondaryText,
                    ),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    height:
                        // The step card stacks vertically below ~440 px wide.
                        (constraints.maxWidth < 350
                            ? 340
                            : constraints.maxWidth < 440
                            ? 296
                            : 245) +
                        ((MediaQuery.textScalerOf(context).scale(1) - 1).clamp(
                              0,
                              1,
                            ) *
                            400),
                    child: PageView.builder(
                      controller: _controller,
                      itemCount: _steps.length,
                      onPageChanged: (value) => setState(() => _page = value),
                      itemBuilder: (_, index) => SingleChildScrollView(
                        child: ActivityStepCard(
                          step: index + 1,
                          icon: _steps[index].$1,
                          title: _steps[index].$2,
                          description: _steps[index].$3,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      _steps.length,
                      (index) => AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        width: 11,
                        height: 11,
                        margin: const EdgeInsets.symmetric(horizontal: 5),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: index == _page
                              ? AppTheme.darkGreen
                              : const Color(0xFFCDEAD9),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  if (_page == 0)
                    NatureWalkActionButton(
                      label: 'Seterusnya',
                      icon: Icons.chevron_right,
                      color: AppTheme.forestGreen,
                      onPressed: () => _move(1),
                    )
                  else if (_page == 3) ...[
                    NatureWalkActionButton(
                      label: 'Mulakan Pemerhatian',
                      icon: Icons.eco,
                      color: AppTheme.forestGreen,
                      onPressed: widget.onStart,
                    ),
                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: () => _move(_page - 1),
                      child: const Text('Sebelumnya'),
                    ),
                  ] else
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 56,
                            child: OutlinedButton(
                              onPressed: () => _move(_page - 1),
                              child: const FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text('Sebelumnya'),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: NatureWalkActionButton(
                            label: 'Seterusnya',
                            icon: Icons.chevron_right,
                            color: AppTheme.forestGreen,
                            onPressed: () => _move(_page + 1),
                          ),
                        ),
                      ],
                    ),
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
      onSelected: widget.onTabSelected,
    ),
  );
}
