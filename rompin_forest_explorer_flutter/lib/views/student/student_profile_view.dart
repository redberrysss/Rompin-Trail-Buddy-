import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../theme/app_theme.dart';
import '../../theme/forest_art.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../services/activity_data_service.dart';
import '../../models/student_activity_progress.dart';
import '../../models/student_discovery.dart';
import 'student_group_card.dart';

class StudentProfileView extends StatefulWidget {
  const StudentProfileView({
    super.key,
    this.loadProgress,
    this.loadDiscoveries,
    this.loadGroup,
    required this.participantID,
    required this.participantName,
  });

  final String participantID;
  final String participantName;

  final Future<Map<int, StudentActivityProgress>> Function()? loadProgress;
  final Future<StudentDiscoveryResult> Function()? loadDiscoveries;
  final Future<String?> Function()? loadGroup;
  @override
  State<StudentProfileView> createState() => _StudentProfileViewState();
}

class _StudentProfileViewState extends State<StudentProfileView> {
  int _discoveryCount = 0;
  Map<int, StudentActivityProgress> _progress = const {};
  bool _isLoadingStats = true;
  String? _statsError;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _subscription;

  int get _completedCount =>
      _progress.values.where((activity) => activity.isCompleted).length;
  int get _activityCount =>
      _progress.values.where((activity) => activity.progress > 0).length;

  List<Map<String, dynamic>> get _badges => [
    {'emoji': '🌳', 'title': 'Penjelajah', 'unlocked': _discoveryCount >= 1},
    {'emoji': '🌿', 'title': 'Sahabat', 'unlocked': _activityCount >= 1},
    {'emoji': '🔍', 'title': 'Detektif', 'unlocked': _discoveryCount >= 5},
    {
      'emoji': '🎨',
      'title': 'Artis',
      'unlocked': _progress[4]?.isCompleted == true,
    },
    {'emoji': '⭐', 'title': 'Juara', 'unlocked': _completedCount >= 4},
    {
      'emoji': '🏆',
      'title': 'Master',
      'unlocked': _completedCount >= 4 && _discoveryCount >= 10,
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadStats();
    if (widget.loadDiscoveries == null && widget.loadProgress == null) {
      _subscription = FirebaseFirestore.instance
          .collection('users')
          .doc(widget.participantID)
          .snapshots()
          .skip(1)
          .listen(
            (_) {
              if (mounted && !_isLoadingStats) _loadStats();
            },
            onError: (Object error) {
              if (mounted) _loadStats();
            },
          );
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _loadStats() async {
    if (mounted) {
      setState(() {
        _isLoadingStats = true;
        _statsError = null;
      });
    }
    try {
      final discoveriesFuture =
          (widget.loadDiscoveries?.call() ??
          ActivityDataService.instance.loadStudentDiscoveries(
            widget.participantID,
          ));
      final progressFuture =
          (widget.loadProgress?.call() ??
          ActivityDataService.instance.loadStudentProgress(
            widget.participantID,
          ));
      final (discoveries, progress) = await (
        discoveriesFuture,
        progressFuture,
      ).wait;
      if (!mounted) return;
      setState(() {
        _discoveryCount = discoveries.items.length;
        _progress = progress;
        _isLoadingStats = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _statsError = error.toString();
        _isLoadingStats = false;
      });
    }
  }

  void _showLogoutDialog(BuildContext context, AuthViewModel authVM) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        ),
        title: const Text(
          'Log Keluar',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: AppTheme.onSurface,
          ),
        ),
        content: const Text(
          'Anda akan log keluar dari aplikasi.',
          style: TextStyle(
            fontSize: AppTheme.fontSizeBody,
            color: AppTheme.secondaryText,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
            },
            child: const Text(
              'Batal',
              style: TextStyle(
                color: AppTheme.secondaryText,
                fontWeight: AppTheme.weightMedium,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              authVM.signOut();
            },
            child: const Text(
              'Log Keluar',
              style: TextStyle(
                color: AppTheme.softOrange,
                fontWeight: AppTheme.weightSemiBold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthViewModel>(
      builder: (context, authVM, _) {
        return Scaffold(
          backgroundColor: AppTheme.creamBackground,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppTheme.paddingStandard),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  _buildProfileHeader(),
                  const SizedBox(height: 20),
                  _buildStatsRow(),
                  if (_statsError != null) ...[
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: _loadStats,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Muat semula statistik'),
                    ),
                  ],
                  const SizedBox(height: 20),
                  _buildAchievementsSection(),
                  const SizedBox(height: 20),
                  _buildBadgesGrid(),
                  const SizedBox(height: 24),
                  StudentGroupCard(
                    loadGroup: widget.loadGroup,
                    userId: widget.participantID,
                    userName: widget.participantName,
                  ),
                  const SizedBox(height: 24),
                  _buildLogoutButton(context, authVM),
                  const SizedBox(height: 12),
                  _buildDeleteAccountButton(context, authVM),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildProfileHeader() {
    return ForestBanner(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.participantName,
            style: const TextStyle(
              fontSize: 28,
              height: 1.15,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Pengembara Alam',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFFFFE29A),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow() {
    final stats = [
      {
        'icon': Icons.star_outline,
        'value': '$_discoveryCount',
        'label': 'Penemuan',
      },
      {
        'icon': Icons.check_circle_outline,
        'value': '$_completedCount',
        'label': 'Selesai',
      },
      {
        'icon': Icons.park_outlined,
        'value': '$_activityCount',
        'label': 'Aktiviti',
      },
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns =
            constraints.maxWidth / MediaQuery.textScalerOf(context).scale(1) <
                240
            ? 1
            : 3;
        return Wrap(
          runSpacing: 8,
          children: stats.map((stat) {
            return SizedBox(
              width: constraints.maxWidth / columns,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: AppTheme.cardBackground,
                  borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Icon(
                      stat['icon'] as IconData,
                      size: 22,
                      color: AppTheme.forestGreen,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _isLoadingStats ? '…' : stat['value'] as String,
                      style: const TextStyle(
                        fontSize: AppTheme.fontSizeHeadline,
                        fontWeight: AppTheme.weightBold,
                        color: AppTheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      stat['label'] as String,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: AppTheme.fontSizeSmall,
                        color: AppTheme.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildAchievementsSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppTheme.paddingMedium),
      decoration: BoxDecoration(
        color: AppTheme.cardBackground,
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        border: Border.all(color: AppTheme.dividerColor),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.emoji_events_outlined,
            size: 24,
            color: AppTheme.softOrange,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Teruskan penerokaan untuk membuka pencapaian!',
              style: TextStyle(
                fontSize: AppTheme.fontSizeCaption,
                color: AppTheme.secondaryText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBadgesGrid() {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final width = MediaQuery.sizeOf(context).width;
    final columns = width < 360 || scale > 1.4 ? 2 : 3;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Lencana',
          style: TextStyle(
            fontSize: AppTheme.fontSizeBody,
            fontWeight: AppTheme.weightSemiBold,
            color: AppTheme.onSurface,
          ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: columns,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio:
              ((width - 40 - (columns - 1) * 10) / columns) /
              (126 + (scale - 1).clamp(0, 3) * 120),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: _badges.map((badge) {
            final isUnlocked = badge['unlocked'] as bool;
            return Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.cardBackground,
                borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Opacity(
                opacity: isUnlocked ? 1.0 : 0.4,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        badge['emoji'] as String,
                        style: TextStyle(
                          fontSize: 36,
                          color: isUnlocked ? null : Colors.grey,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      badge['title'] as String,
                      style: TextStyle(
                        fontSize: AppTheme.fontSizeSmall,
                        fontWeight: AppTheme.weightMedium,
                        color: isUnlocked
                            ? AppTheme.onSurface
                            : AppTheme.secondaryText,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    if (!isUnlocked)
                      const Icon(
                        Icons.lock_outline,
                        size: 12,
                        color: AppTheme.secondaryText,
                      ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildLogoutButton(BuildContext context, AuthViewModel authVM) =>
      SecondaryButton(
        text: 'Log Keluar',
        icon: Icons.logout_outlined,
        onPressed: authVM.isLoading
            ? null
            : () => _showLogoutDialog(context, authVM),
      );

  Widget _buildDeleteAccountButton(BuildContext context, AuthViewModel authVM) {
    return SizedBox(
      width: double.infinity,
      child: TextButton.icon(
        icon: const Icon(Icons.delete_forever_outlined),
        label: const Text('Padam Akaun'),
        style: TextButton.styleFrom(foregroundColor: AppTheme.error),
        onPressed: authVM.isLoading
            ? null
            : () async {
                final passwordController = TextEditingController();
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: const Text('Padam Akaun'),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Semua penemuan, kemajuan dan gambar anda akan '
                          'dipadam secara kekal. Masukkan kata laluan untuk '
                          'mengesahkan.',
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: passwordController,
                          obscureText: true,
                          decoration: const InputDecoration(
                            labelText: 'Kata laluan',
                          ),
                        ),
                      ],
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext, false),
                        child: const Text('Batal'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(dialogContext, true),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.gentleCoral,
                        ),
                        child: const Text('Padam Kekal'),
                      ),
                    ],
                  ),
                );
                final password = passwordController.text;
                passwordController.dispose();
                if (confirmed == true && password.isNotEmpty) {
                  final deleted = await authVM.deleteAccount(password);
                  if (!deleted && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          authVM.errorMessage ?? 'Akaun gagal dipadam.',
                        ),
                      ),
                    );
                  }
                }
              },
      ),
    );
  }
}
