import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../viewmodels/treasure_hunt_controller.dart';
import '../main_tab_view.dart';
import 'widgets/treasure_widgets.dart';

class TreasurePreviewScreen extends StatefulWidget {
  const TreasurePreviewScreen({
    super.key,
    required this.controller,
    required this.onBack,
    required this.onSaved,
    required this.onSkip,
    required this.onTabSelected,
  });
  final TreasureHuntController controller;
  final VoidCallback onBack, onSaved;
  final Future<void> Function() onSkip;
  final ValueChanged<int> onTabSelected;
  @override
  State<TreasurePreviewScreen> createState() => _TreasurePreviewScreenState();
}

class _TreasurePreviewScreenState extends State<TreasurePreviewScreen> {
  bool success = false;
  String? savedName;
  Future<void> _use() async {
    savedName = widget.controller.currentItem?.name;
    if (await widget.controller.usePhoto()) {
      if (!mounted) return;
      setState(() => success = true);
      await Future<void>.delayed(const Duration(seconds: 5));
      if (!mounted) return;
      widget.controller.discardPreview();
      widget.onSaved();
    }
  }

  Future<void> _retake() async {
    widget.controller.discardPreview();
    await widget.controller.takePhoto();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !widget.controller.isBusy && !success,
    child: Scaffold(
      backgroundColor: AppTheme.creamBackground,
      body: SafeArea(
        child: AnimatedBuilder(
          animation: widget.controller,
          builder: (context, _) {
            final file = widget.controller.previewImage;
            return Stack(
              children: [
                SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 34),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 680),
                      child: Column(
                        children: [
                          TreasureBackButton(
                            onPressed: widget.controller.isBusy
                                ? () {}
                                : widget.onBack,
                          ),
                          const Text(
                            'Gambar',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.darkGreen,
                            ),
                          ),
                          const SizedBox(height: 18),
                          if (file != null)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(28),
                              child: Image.file(
                                file,
                                width: double.infinity,
                                fit: BoxFit.contain,
                              ),
                            )
                          else
                            const SizedBox(
                              height: 260,
                              child: Center(
                                child: Text('Tiada gambar dipilih.'),
                              ),
                            ),
                          if (widget.controller.uploadProgress > 0) ...[
                            const SizedBox(height: 14),
                            LinearProgressIndicator(
                              value: widget.controller.uploadProgress,
                            ),
                          ],
                          if (widget.controller.errorMessage != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              widget.controller.errorMessage!,
                              style: const TextStyle(color: AppTheme.error),
                            ),
                          ],
                          const SizedBox(height: 18),
                          SizedBox(
                            width: double.infinity,
                            height: 58,
                            child: FilledButton.icon(
                              onPressed:
                                  widget.controller.isBusy || file == null
                                  ? null
                                  : _use,
                              icon: const Icon(Icons.check_circle),
                              label: const Text('Gunakan'),
                            ),
                          ),
                          const SizedBox(height: 9),
                          SizedBox(
                            width: double.infinity,
                            height: 56,
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppTheme.softBlue,
                              ),
                              onPressed: widget.controller.isBusy
                                  ? null
                                  : _retake,
                              icon: const Icon(Icons.camera_alt),
                              label: const Text('Ambil Semula'),
                            ),
                          ),
                          const SizedBox(height: 9),
                          SizedBox(
                            width: double.infinity,
                            height: 54,
                            child: OutlinedButton.icon(
                              onPressed: widget.controller.isBusy
                                  ? null
                                  : widget.onSkip,
                              icon: const Icon(Icons.skip_next),
                              label: const Text('Langkau'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (success)
                  Positioned.fill(
                    child: ColoredBox(
                      color: Colors.black38,
                      child: Center(
                        child: Container(
                          margin: const EdgeInsets.all(30),
                          padding: const EdgeInsets.all(28),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF2FFF6),
                            borderRadius: BorderRadius.circular(28),
                            boxShadow: const [
                              BoxShadow(color: Colors.black26, blurRadius: 24),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('🎉', style: TextStyle(fontSize: 55)),
                              const Text(
                                'Tahniah!',
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w900,
                                  color: AppTheme.darkGreen,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Anda menjumpai $savedName.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 17,
                                  color: AppTheme.darkGreen,
                                ),
                              ),
                              const SizedBox(height: 12),
                              const Icon(
                                Icons.check_circle,
                                color: AppTheme.emerald,
                                size: 34,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
      bottomNavigationBar: AppBottomNavigationBar(
        isFacilitator: false,
        currentIndex: 2,
        onSelected: widget.onTabSelected,
      ),
    ),
  );
}
