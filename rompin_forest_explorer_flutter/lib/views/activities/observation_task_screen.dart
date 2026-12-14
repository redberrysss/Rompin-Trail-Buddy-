import 'package:flutter/material.dart';
import 'widgets/permission_recovery.dart';

import '../../theme/app_theme.dart';
import '../../viewmodels/nature_walk_controller.dart';
import '../main_tab_view.dart';
import 'widgets/nature_walk_widgets.dart';

class ObservationTaskScreen extends StatelessWidget {
  const ObservationTaskScreen({
    super.key,
    required this.controller,
    required this.onBack,
    required this.onCompleted,
    required this.onTabSelected,
  });

  final NatureWalkController controller;
  final VoidCallback onBack;
  final VoidCallback onCompleted;
  final ValueChanged<int> onTabSelected;

  Future<void> _manual(BuildContext context) async {
    final item = controller.currentItem;
    if (item == null) return;
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            8,
            24,
            MediaQuery.viewInsetsOf(sheetContext).bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(item.icon, style: const TextStyle(fontSize: 54)),
              const SizedBox(height: 12),
              Text(
                'Sahkan ${item.name}?',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.darkGreen,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Item ini akan ditandakan selesai secara manual tanpa gambar.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(sheetContext, false),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(sheetContext, true),
                      child: const Text('Sahkan'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed == true) {
      final saved = await controller.completeManually();
      if (saved && controller.state.isComplete) onCompleted();
    }
  }

  Future<void> _skip(BuildContext context) async {
    final item = controller.currentItem;
    if (item == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Langkau Item'),
        content: Text('Adakah anda pasti mahu melangkau ${item.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Langkau'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      final saved = await controller.skipCurrent();
      if (saved && controller.state.isComplete) onCompleted();
    }
  }

  Future<void> _usePhoto() async {
    final saved = await controller.usePhoto();
    if (saved && controller.state.isComplete) onCompleted();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.creamBackground,
    body: SafeArea(
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          if (controller.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (controller.currentItem == null && !controller.state.isComplete) {
            return _LoadError(
              message:
                  controller.errorMessage ??
                  'Pemerhatian tidak dapat dimuatkan.',
              onRetry: controller.initialize,
              onBack: onBack,
            );
          }
          final item = controller.currentItem;
          return LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: Column(
                    children: [
                      NatureWalkBackButton(onPressed: onBack),
                      const SizedBox(height: 18),
                      ActivityProgressCard(state: controller.state),
                      const SizedBox(height: 18),
                      if (item != null)
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 260),
                          transitionBuilder: (child, animation) =>
                              FadeTransition(
                                opacity: animation,
                                child: SlideTransition(
                                  position: Tween(
                                    begin: const Offset(.04, 0),
                                    end: Offset.zero,
                                  ).animate(animation),
                                  child: child,
                                ),
                              ),
                          child: Column(
                            key: ValueKey(item.id),
                            children: [
                              ObservationObjectCard(item: item),
                              const SizedBox(height: 16),
                              if (controller.previewImage == null) ...[
                                NatureWalkActionButton(
                                  label: 'Ambil Gambar',
                                  icon: Icons.camera_alt_rounded,
                                  color: AppTheme.forestGreen,
                                  onPressed: controller.isBusy
                                      ? null
                                      : controller.takePhoto,
                                ),
                                const SizedBox(height: 12),
                                NatureWalkActionButton(
                                  label: 'Pilih Secara Manual',
                                  icon: Icons.touch_app_rounded,
                                  color: AppTheme.softBlue,
                                  onPressed: controller.isBusy
                                      ? null
                                      : () => _manual(context),
                                ),
                              ] else ...[
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(24),
                                  child: Image.file(
                                    controller.previewImage!,
                                    width: double.infinity,
                                    height: 240,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                if (controller.isReadingText)
                                  const Padding(
                                    padding: EdgeInsets.all(10),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        SizedBox.square(
                                          dimension: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        ),
                                        SizedBox(width: 10),
                                        Text('Mengesan teks...'),
                                      ],
                                    ),
                                  )
                                else if ((controller.previewOcrText ?? '')
                                    .isNotEmpty)
                                  _InfoCard(
                                    icon: Icons.text_fields,
                                    text:
                                        'Teks dikesan: ${controller.previewOcrText}',
                                  ),
                                const SizedBox(height: 10),
                                Column(
                                  children: [
                                    NatureWalkActionButton(
                                      label: 'Guna Gambar Ini',
                                      icon: Icons.check_circle,
                                      color: AppTheme.forestGreen,
                                      loading: controller.isBusy,
                                      onPressed: _usePhoto,
                                    ),
                                    const SizedBox(height: 10),
                                    SizedBox(
                                      width: double.infinity,
                                      height: 56,
                                      child: OutlinedButton.icon(
                                        onPressed: controller.isBusy
                                            ? null
                                            : controller.retake,
                                        icon: const Icon(Icons.replay),
                                        label: const Text('Ambil Semula'),
                                      ),
                                    ),
                                  ],
                                ),
                                if (controller.isBusy &&
                                    controller.uploadProgress > 0) ...[
                                  const SizedBox(height: 12),
                                  LinearProgressIndicator(
                                    value: controller.uploadProgress,
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    'Memuat naik ${(controller.uploadProgress * 100).round()}%',
                                  ),
                                ],
                              ],
                              const SizedBox(height: 12),
                              _OcrCard(controller: controller),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                height: 54,
                                child: OutlinedButton.icon(
                                  onPressed: controller.isBusy
                                      ? null
                                      : () => _skip(context),
                                  style: OutlinedButton.styleFrom(
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(22),
                                    ),
                                  ),
                                  icon: const Icon(Icons.skip_next),
                                  label: const Text(
                                    'Langkau Item Ini',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      PermissionRecovery(message: controller.errorMessage),
                      if (controller.errorMessage != null) ...[
                        const SizedBox(height: 12),
                        _InfoCard(
                          icon: Icons.info_outline,
                          text: controller.errorMessage!,
                          error: true,
                        ),
                      ],
                      SizedBox(
                        height: 24 + MediaQuery.paddingOf(context).bottom,
                      ),
                    ],
                  ),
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

class _OcrCard extends StatelessWidget {
  const _OcrCard({required this.controller});
  final NatureWalkController controller;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: AppTheme.dividerColor),
    ),
    child: Row(
      children: [
        const Icon(Icons.document_scanner_outlined, color: AppTheme.darkGreen),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Mod OCR: ${controller.ocrEnabled ? 'Hidup' : 'Mati'}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppTheme.darkGreen,
                ),
              ),
              const Text(
                'Kesan teks pada objek',
                style: TextStyle(fontSize: 13, color: AppTheme.secondaryText),
              ),
            ],
          ),
        ),
        Switch(
          value: controller.ocrEnabled,
          onChanged: controller.isBusy ? null : controller.toggleOcr,
        ),
      ],
    ),
  );
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.icon, required this.text, this.error = false});
  final IconData icon;
  final String text;
  final bool error;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: (error ? AppTheme.gentleCoral : AppTheme.lightGreen).withValues(
        alpha: .14,
      ),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        Icon(icon, color: error ? AppTheme.gentleCoral : AppTheme.forestGreen),
        const SizedBox(width: 10),
        Expanded(child: Text(text)),
      ],
    ),
  );
}

class _LoadError extends StatelessWidget {
  const _LoadError({
    required this.message,
    required this.onRetry,
    required this.onBack,
  });
  final String message;
  final VoidCallback onRetry;
  final VoidCallback onBack;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(onPressed: onRetry, child: const Text('Cuba Lagi')),
          TextButton(onPressed: onBack, child: const Text('Kembali')),
        ],
      ),
    ),
  );
}
