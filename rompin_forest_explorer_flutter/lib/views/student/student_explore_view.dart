import 'dart:io';

import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../models/observation_record.dart';
import '../../models/student_discovery.dart';
import '../../services/activity_data_service.dart';
import '../../services/storage_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/forest_art.dart';
import 'discovery_capture_screen.dart';

class StudentExploreView extends StatefulWidget {
  const StudentExploreView({
    super.key,
    required this.participantID,
    this.loadDiscoveries,
  });

  final String participantID;

  final Future<StudentDiscoveryResult> Function()? loadDiscoveries;
  @override
  State<StudentExploreView> createState() => _StudentExploreViewState();
}

class _StudentExploreViewState extends State<StudentExploreView> {
  CapturedDiscovery? _pendingDiscovery;
  String? _pendingId;
  String? _recentError;
  bool _isCapturing = false;
  bool _isLoadingRecent = true;
  List<StudentDiscovery> _recentDiscoveries = const [];

  @override
  void initState() {
    super.initState();
    _loadRecentDiscoveries();
  }

  Future<void> _loadRecentDiscoveries() async {
    try {
      final result =
          await (widget.loadDiscoveries?.call() ??
              ActivityDataService.instance.loadStudentDiscoveries(
                widget.participantID,
              ));
      if (!mounted) return;
      setState(() {
        _recentDiscoveries = result.items.take(3).toList();
        _isLoadingRecent = false;
        _recentError = result.sourceErrors.isEmpty
            ? null
            : 'Sesetengah penemuan tidak dapat dimuatkan.';
      });
    } catch (error) {
      debugPrint('[StudentExploreView] Recent discoveries failed: $error');
      if (mounted) {
        setState(() {
          _isLoadingRecent = false;
          _recentError = 'Penemuan tidak dapat dimuatkan. Semak sambungan.';
        });
      }
    }
  }

  static const List<Map<String, String>> _categories = [
    {'emoji': '🌳', 'title': 'Pokok', 'description': 'Perhatikan pokok'},
    {'emoji': '🌸', 'title': 'Bunga', 'description': 'Temui bunga cantik'},
    {'emoji': '🦋', 'title': 'Serangga', 'description': 'Perhatikan serangga'},
    {'emoji': '🐦', 'title': 'Burung', 'description': 'Dengar kicauan burung'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.creamBackground,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.paddingStandard),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              _buildExploreHeader(),
              const SizedBox(height: 20),
              _buildCameraButton(context),
              if (_pendingDiscovery != null) ...[
                const SizedBox(height: 12),
                const Text(
                  'Penemuan belum disimpan. Cuba semula apabila sambungan tersedia.',
                ),
                TextButton(
                  onPressed: _isCapturing
                      ? null
                      : () async {
                          final discard = await showDialog<bool>(
                            context: context,
                            builder: (d) => AlertDialog(
                              title: const Text(
                                'Buang penemuan belum disimpan?',
                              ),
                              content: const Text(
                                'Gambar dan butiran ini belum disimpan ke akaun anda.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(d, false),
                                  child: const Text('Kembali'),
                                ),
                                FilledButton(
                                  onPressed: () => Navigator.pop(d, true),
                                  child: const Text('Buang'),
                                ),
                              ],
                            ),
                          );
                          if (discard == true && mounted) {
                            setState(() {
                              _pendingDiscovery = null;
                              _pendingId = null;
                            });
                          }
                        },
                  child: const Text('Buang dan ambil gambar baharu'),
                ),
              ],
              const SizedBox(height: 24),
              _buildCategoriesHeader(),
              const SizedBox(height: 12),
              _buildCategoryGrid(context),
              const SizedBox(height: 24),
              _buildRecentDiscoveries(),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExploreHeader() {
    return const ForestBanner(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Apa yang anda nampak?',
            style: TextStyle(
              fontSize: 26,
              height: 1.15,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Gunakan kamera untuk terokai alam sekitar',
            style: TextStyle(fontSize: 16, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildCameraButton(BuildContext context) {
    return RoundedButton(
      text: _isCapturing
          ? 'Menyimpan...'
          : (_pendingDiscovery != null ? 'Cuba simpan semula' : 'Buka Kamera'),
      isLoading: _isCapturing,
      icon: Icons.camera_alt_outlined,
      onPressed: _isCapturing ? null : _captureDiscovery,
    );
  }

  Future<void> _captureDiscovery({String? category}) async {
    if (_isCapturing) return;
    setState(() => _isCapturing = true);
    try {
      final details =
          _pendingDiscovery ??
          await Navigator.push<CapturedDiscovery>(
            context,
            MaterialPageRoute(
              builder: (_) => DiscoveryCaptureScreen(
                initialCategory: category ?? 'Lain-lain',
              ),
            ),
          );
      if (details == null || !mounted) return;
      _pendingDiscovery = details;
      final id = _pendingId ??= const Uuid().v4();
      final storagePath = 'users/${widget.participantID}/activity_1/$id.jpg';
      final downloadURL = await StorageService.instance.uploadFile(
        storagePath,
        File(details.path),
      );
      if (!mounted) return;
      final now = DateTime.now();
      final record = ObservationRecord(
        id: id,
        ownerId: widget.participantID,
        participantId: widget.participantID,
        sessionId: 'camera_$id',
        activityNumber: 1,
        category: details.category,
        objectName: details.name,
        detectedLabel: details.prediction?.label,
        confidence: details.prediction?.confidence,
        isConfirmed: true,
        imageStoragePath: storagePath,
        imageDownloadURL: downloadURL,
        createdAt: now,
        updatedAt: now,
      );
      await ActivityDataService.instance
          .saveRecord(
            personalCollection: 'observations',
            groupCollection: 'observations',
            id: id,
            data: record.toMap(),
          )
          .timeout(const Duration(seconds: 30));
      _pendingDiscovery = null;
      _pendingId = null;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Penemuan dan gambar berjaya disimpan.')),
      );
      await _loadRecentDiscoveries();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Penemuan belum disimpan. Semak sambungan dan tekan Cuba simpan semula. Gambar dikekalkan selagi halaman ini dibuka.',
          ),
          backgroundColor: AppTheme.gentleCoral,
        ),
      );
    } finally {
      if (mounted) setState(() => _isCapturing = false);
    }
  }

  Widget _buildCategoriesHeader() {
    return const Text(
      'Kategori',
      style: TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w800,
        color: AppTheme.onSurface,
      ),
    );
  }

  Widget _buildCategoryGrid(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    return LayoutBuilder(
      builder: (context, constraints) {
        final useSingleColumn = constraints.maxWidth < 330 || textScale > 1.4;
        return GridView.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: useSingleColumn ? 1 : 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: useSingleColumn
                ? 150 + (textScale - 1).clamp(0, 1) * 40
                : 180 + (textScale - 1).clamp(0, 1) * 80,
          ),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _categories.length,
          itemBuilder: (context, index) {
            final cat = _categories[index];
            return ScaleButton(
              onTap: () {
                _captureDiscovery(category: cat['title']);
              },
              child: Container(
                padding: const EdgeInsets.all(AppTheme.paddingMedium),
                decoration: BoxDecoration(
                  color: const [
                    Color(0xFFE3F3E8),
                    Color(0xFFFBE8EC),
                    Color(0xFFE5EFF8),
                    Color(0xFFFFF1CF),
                  ][index % 4],
                  borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          cat['emoji']!,
                          style: const TextStyle(fontSize: 54),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      cat['title']!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: AppTheme.fontSizeBody,
                        fontWeight: AppTheme.weightSemiBold,
                        color: AppTheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      cat['description']!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: AppTheme.fontSizeCaption,
                        color: AppTheme.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildRecentDiscoveries() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Penemuan Terkini',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: AppTheme.onSurface,
          ),
        ),
        const SizedBox(height: 12),
        if (_recentError != null) ...[
          Text(_recentError!, style: const TextStyle(color: AppTheme.error)),
          TextButton(
            onPressed: _loadRecentDiscoveries,
            child: const Text('Cuba lagi'),
          ),
        ],
        if (_isLoadingRecent)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(color: AppTheme.forestGreen),
            ),
          )
        else if (_recentDiscoveries.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
            decoration: BoxDecoration(
              color: AppTheme.cardBackground,
              borderRadius: BorderRadius.circular(AppTheme.radiusCard),
              border: Border.all(color: AppTheme.dividerColor, width: 1),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.search,
                  size: 40,
                  color: AppTheme.secondaryText.withValues(alpha: 0.4),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Belum ada penemuan.',
                  style: TextStyle(
                    fontSize: AppTheme.fontSizeBody,
                    fontWeight: AppTheme.weightMedium,
                    color: AppTheme.secondaryText,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Mulakan penerokaan!',
                  style: TextStyle(
                    fontSize: AppTheme.fontSizeCaption,
                    color: AppTheme.secondaryText,
                  ),
                ),
              ],
            ),
          )
        else
          SizedBox(
            height: 150,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _recentDiscoveries.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final discovery = _recentDiscoveries[index];
                return SizedBox(
                  width: 135,
                  child: Material(
                    color: AppTheme.cardBackground,
                    borderRadius: BorderRadius.circular(12),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: discovery.imageUrl == null
                              ? const Icon(Icons.broken_image_outlined)
                              : Image.network(
                                  discovery.imageUrl!,
                                  cacheWidth: 400,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) =>
                                      const Icon(Icons.broken_image_outlined),
                                ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(8),
                          child: Text(
                            discovery.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: AppTheme.fontSizeSmall,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
