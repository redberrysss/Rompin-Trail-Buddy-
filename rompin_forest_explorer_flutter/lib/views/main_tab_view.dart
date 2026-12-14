import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../services/activity_data_service.dart';
import '../models/student_activity_progress.dart';
import '../models/student_discovery.dart';
import '../services/calm_sound_service.dart';
import '../viewmodels/auth_viewmodel.dart';
import 'calm/calm_sound_view.dart';
import 'student/student_home_view.dart';
import 'student/student_explore_view.dart';
import 'student/student_activities_view.dart';
import 'student/student_discoveries_view.dart';
import 'student/student_profile_view.dart';
import 'facilitator/facilitator_dashboard_view.dart';
import 'facilitator/facilitator_students_view.dart';
import 'facilitator/facilitator_activities_view.dart';
import 'facilitator/facilitator_reports_view.dart';
import 'facilitator/facilitator_profile_view.dart';

final ValueNotifier<int> mainTabIndexNotifier = ValueNotifier<int>(0);

class MainTabView extends StatefulWidget {
  final String? participantID;
  final String? participantName;

  const MainTabView({
    super.key,
    this.participantID,
    this.participantName,
    this.loadData,
    this.loadProgress,
    this.loadDiscoveries,
    this.loadGroup,
  });
  final Future<ActivityDataBundle> Function()? loadData;
  final Future<Map<int, StudentActivityProgress>> Function()? loadProgress;
  final Future<StudentDiscoveryResult> Function()? loadDiscoveries;
  final Future<String?> Function()? loadGroup;

  @override
  State<MainTabView> createState() => _MainTabViewState();
}

class _MainTabViewState extends State<MainTabView> {
  int _currentIndex = 0;
  final List<Widget?> _studentTabCache = List<Widget?>.filled(5, null);
  final List<Widget?> _facilitatorTabCache = List<Widget?>.filled(5, null);

  @override
  void initState() {
    super.initState();
    _currentIndex = mainTabIndexNotifier.value.clamp(0, 4);
    mainTabIndexNotifier.addListener(_syncTabIndex);
  }

  void _syncTabIndex() {
    final next = mainTabIndexNotifier.value.clamp(0, 4);
    if (mounted && _currentIndex != next) {
      setState(() => _currentIndex = next);
    }
  }

  @override
  void didUpdateWidget(covariant MainTabView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.participantID != widget.participantID ||
        oldWidget.participantName != widget.participantName ||
        oldWidget.loadData != widget.loadData ||
        oldWidget.loadProgress != widget.loadProgress ||
        oldWidget.loadDiscoveries != widget.loadDiscoveries ||
        oldWidget.loadGroup != widget.loadGroup) {
      _studentTabCache.fillRange(0, 5, null);
      _facilitatorTabCache.fillRange(0, 5, null);
    }
  }

  @override
  void dispose() {
    mainTabIndexNotifier.removeListener(_syncTabIndex);
    // Logging out ends any calming sound.
    scheduleMicrotask(CalmSoundService.instance.stop);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authVM = context.watch<AuthViewModel>();
    final isFasilitator = authVM.isFasilitator;

    return Scaffold(
      backgroundColor: AppTheme.creamBackground,
      body: KeyedSubtree(
        key: ValueKey('$isFasilitator:${widget.participantID}'),
        child: IndexedStack(
          index: _currentIndex,
          children: isFasilitator ? _lazyFacilitatorTabs() : _lazyStudentTabs(),
        ),
      ),
      bottomNavigationBar: _floatingTabBar(isFasilitator),
    );
  }

  List<Widget> _facilitatorTabs() {
    return [
      FacilitatorDashboardView(loadData: widget.loadData),
      FacilitatorStudentsView(loadData: widget.loadData),
      FacilitatorActivitiesView(loadData: widget.loadData),
      FacilitatorReportsView(loadData: widget.loadData),
      FacilitatorProfileView(loadData: widget.loadData),
    ];
  }

  List<Widget> _lazyFacilitatorTabs() {
    final definitions = _facilitatorTabs();
    _facilitatorTabCache[_currentIndex] ??= definitions[_currentIndex];
    return List.generate(
      definitions.length,
      (index) => _facilitatorTabCache[index] ?? const SizedBox.shrink(),
    );
  }

  List<Widget> _studentTabs() {
    final pid = widget.participantID ?? '';
    final pname = widget.participantName ?? 'Peserta';
    return [
      StudentHomeView(
        participantID: pid,
        participantName: pname,
        loadProgress: widget.loadProgress,
      ),
      StudentExploreView(
        participantID: pid,
        loadDiscoveries: widget.loadDiscoveries,
      ),
      StudentActivitiesView(
        participantID: pid,
        participantName: pname,
        loadProgress: widget.loadProgress,
      ),
      StudentDiscoveriesView(
        participantID: pid,
        loadDiscoveries: widget.loadDiscoveries,
      ),
      StudentProfileView(
        participantID: pid,
        participantName: pname,
        loadDiscoveries: widget.loadDiscoveries,
        loadProgress: widget.loadProgress,
        loadGroup: widget.loadGroup,
      ),
    ];
  }

  List<Widget> _lazyStudentTabs() {
    final definitions = _studentTabs();
    _studentTabCache[_currentIndex] ??= definitions[_currentIndex];
    return List.generate(
      definitions.length,
      (index) => _studentTabCache[index] ?? const SizedBox.shrink(),
    );
  }

  Widget _floatingTabBar(bool isFasilitator) {
    return AppBottomNavigationBar(
      isFacilitator: isFasilitator,
      currentIndex: _currentIndex,
      onSelected: (index) => mainTabIndexNotifier.value = index,
    );
  }
}

class AppBottomNavigationBar extends StatelessWidget {
  const AppBottomNavigationBar({
    super.key,
    required this.isFacilitator,
    required this.currentIndex,
    required this.onSelected,
  });

  final bool isFacilitator;
  final int currentIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final facilitatorItems = [
      _TabItem(icon: Icons.home_filled, label: 'Laman'),
      _TabItem(icon: Icons.people, label: 'Pelajar'),
      _TabItem(icon: Icons.dashboard, label: 'Aktiviti'),
      _TabItem(icon: Icons.bar_chart, label: 'Laporan'),
      _TabItem(icon: Icons.person, label: 'Profil'),
    ];

    final studentItems = [
      _TabItem(icon: Icons.home_filled, label: 'Laman'),
      _TabItem(icon: Icons.explore, label: 'Teroka'),
      _TabItem(icon: Icons.dashboard, label: 'Aktiviti'),
      _TabItem(icon: Icons.star, label: 'Penemuan'),
      _TabItem(icon: Icons.person, label: 'Profil'),
    ];

    final items = isFacilitator ? facilitatorItems : studentItems;

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(10, 4, 10, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!isFacilitator) ...[
            const CalmSoundBar(),
            const SizedBox(height: 6),
          ],
          DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1F0F4630),
                  blurRadius: 20,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Row(
                children: List.generate(items.length, (index) {
                  final isSelected = currentIndex == index;
                  final item = items[index];
                  final selectedColor = isFacilitator
                      ? AppTheme.forestGreen
                      : AppTheme.darkGreen;
                  return Expanded(
                    child: Semantics(
                      selected: isSelected,
                      button: true,
                      label: item.label,
                      child: InkWell(
                        onTap: () => onSelected(index),
                        borderRadius: BorderRadius.circular(16),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          constraints: const BoxConstraints(minHeight: 58),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 2,
                            vertical: 5,
                          ),
                          decoration: isSelected
                              ? BoxDecoration(
                                  color: const Color(0xFFDDF0E4),
                                  borderRadius: BorderRadius.circular(22),
                                )
                              : null,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                item.icon,
                                size: 25,
                                color: isSelected
                                    ? selectedColor
                                    : AppTheme.secondaryText,
                              ),
                              const SizedBox(height: 3),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  item.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 1.1,
                                    fontWeight: isSelected
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: isSelected
                                        ? selectedColor
                                        : AppTheme.secondaryText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabItem {
  final IconData icon;
  final String label;
  _TabItem({required this.icon, required this.label});
}
