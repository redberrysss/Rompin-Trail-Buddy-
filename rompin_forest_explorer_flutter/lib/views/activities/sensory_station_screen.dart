import 'dart:io';
import 'package:flutter/material.dart';
import 'widgets/permission_recovery.dart';
import '../../models/sensory_activity_models.dart';
import '../../theme/app_theme.dart';
import '../../viewmodels/sensory_activity_controller.dart';
import '../main_tab_view.dart';
import 'widgets/sensory_widgets.dart';

class SensoryStationScreen extends StatelessWidget {
  const SensoryStationScreen({
    super.key,
    required this.controller,
    required this.onBack,
    required this.onProcessed,
    required this.onTabSelected,
  });
  final SensoryActivityController controller;
  final VoidCallback onBack, onProcessed;
  final ValueChanged<int> onTabSelected;

  Future<void> _skip(BuildContext context) async {
    final c = controller.config;
    final yes = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Langkau Stesen'),
        content: Text(
          'Adakah anda pasti mahu melangkau Stesen ${c.order}: ${c.name}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d, true),
            child: const Text('Langkau'),
          ),
        ],
      ),
    );
    if (yes == true && await controller.skip()) onProcessed();
  }

  Widget _choices(
    SensoryStationConfig c,
    SensoryStationResponse r,
    double width,
  ) {
    final cards = c.id == 'hearing';
    final children = c.primaryOptions
        .map(
          (v) => SensoryChoice(
            label: v,
            selected: r.selectedOptions.contains(v),
            orange: c.id == 'touching',
            onTap: () => controller.togglePrimary(v),
          ),
        )
        .toList();
    return cards
        ? GridView.count(
            crossAxisCount: width < 360 ? 1 : 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.25,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: children,
          )
        : Wrap(spacing: 10, runSpacing: 10, children: children);
  }

  List<Widget> _sections(
    SensoryStationConfig c,
    SensoryStationResponse r,
    double width,
  ) => [
    SensorySection(
      title: c.primaryQuestion,
      child: Column(
        children: [
          _choices(c, r, width),
          if (r.selectedOptions.contains('Bunyi lain') ||
              r.selectedOptions.contains('Bau lain')) ...[
            const SizedBox(height: 12),
            TextFormField(
              key: ValueKey(c.id),
              initialValue: r.textResponse,
              onChanged: controller.setText,
              decoration: InputDecoration(
                labelText: c.id == 'hearing'
                    ? 'Nyatakan bunyi lain (pilihan)'
                    : 'Nyatakan bau lain (pilihan)',
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ],
      ),
    ),
    if (c.secondaryQuestion != null) ...[
      const SizedBox(height: 16),
      SensorySection(
        title: c.secondaryQuestion!,
        child: Wrap(
          spacing: 10,
          runSpacing: 10,
          children: c.secondaryOptions
              .map(
                (v) => SensoryChoice(
                  label: v,
                  selected: r.selectedSecondaryOptions.contains(v),
                  orange: c.id == 'touching',
                  onTap: () => controller.toggleSecondary(v),
                ),
              )
              .toList(),
        ),
      ),
    ],
    if (c.reactions.isNotEmpty) ...[
      const SizedBox(height: 16),
      SensorySection(
        title: 'Bagaimana reaksi kamu?',
        child: Wrap(
          spacing: 10,
          runSpacing: 10,
          children: c.reactions
              .map(
                (v) => SensoryChoice(
                  label: v,
                  selected: r.reaction == v,
                  onTap: () => controller.setReaction(v),
                ),
              )
              .toList(),
        ),
      ),
    ],
    if (c.allowPhoto) ...[
      const SizedBox(height: 16),
      _PhotoSection(controller: controller, file: controller.localPhotos[c.id]),
    ],
    if (c.allowAudio) ...[
      const SizedBox(height: 16),
      _AudioSection(controller: controller),
    ],
    const SizedBox(height: 16),
    SensorySection(
      title: 'Bagaimana perasaan kamu?',
      child: FeelingPicker(value: r.feeling, onChanged: controller.setFeeling),
    ),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.creamBackground,
    body: Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFEAF7EF), AppTheme.creamBackground],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: SafeArea(
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            final c = controller.config, r = controller.response;
            return LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: Column(
                      children: [
                        SensoryBackButton(
                          onPressed: () async {
                            if (await controller.saveDraft()) onBack();
                          },
                        ),
                        const SizedBox(height: 14),
                        SensoryProgressCard(state: controller.state),
                        const SizedBox(height: 22),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFE9F6EE), Color(0xFFDDF4E8)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: .7),
                              width: 1.5,
                            ),
                          ),
                          child: Column(
                            children: [
                              Container(
                                width: 84,
                                height: 84,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  gradient: AppTheme.primaryGradient,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppTheme.forestGreen.withValues(
                                        alpha: .25,
                                      ),
                                      blurRadius: 18,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  c.icon,
                                  style: const TextStyle(fontSize: 42),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  'Stesen ${c.order} daripada 4',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                    color: AppTheme.emerald,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                c.title,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 27,
                                  fontWeight: FontWeight.w900,
                                  color: AppTheme.darkGreen,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                c.subtitle,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 15,
                                  color: AppTheme.secondaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        ..._sections(c, r, constraints.maxWidth),
                        if (controller.uploadProgress > 0) ...[
                          const SizedBox(height: 14),
                          LinearProgressIndicator(
                            value: controller.uploadProgress,
                          ),
                        ],
                        PermissionRecovery(message: controller.errorMessage),
                        if (controller.errorMessage != null) ...[
                          const SizedBox(height: 14),
                          Text(
                            controller.errorMessage!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppTheme.error,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        RoundedButton(
                          text: c.order == 4
                              ? 'Simpan & Selesai'
                              : 'Simpan & Seterusnya',
                          icon: c.order == 4
                              ? Icons.check_circle
                              : Icons.arrow_forward,
                          height: 60,
                          isLoading: controller.isBusy,
                          onPressed: controller.isBusy
                              ? null
                              : () async {
                                  if (await controller.submit()) onProcessed();
                                },
                        ),
                        const SizedBox(height: 10),
                        LayoutBuilder(
                          builder: (context, b) => b.maxWidth < 350
                              ? Column(
                                  children: [
                                    _previous(),
                                    const SizedBox(height: 8),
                                    _skipButton(context),
                                  ],
                                )
                              : Row(
                                  children: [
                                    Expanded(child: _previous()),
                                    const SizedBox(width: 10),
                                    Expanded(child: _skipButton(context)),
                                  ],
                                ),
                        ),
                        const SizedBox(height: 10),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ),
    bottomNavigationBar: AppBottomNavigationBar(
      isFacilitator: false,
      currentIndex: 2,
      onSelected: onTabSelected,
    ),
  );

  Widget _previous() => SecondaryButton(
    text: 'Sebelumnya',
    icon: Icons.arrow_back,
    isEnabled: !controller.isBusy && controller.stationIndex > 0,
    onPressed: () async {
      if (await controller.saveDraft()) {
        controller.openStation(controller.stationIndex - 1);
      }
    },
  );
  Widget _skipButton(BuildContext context) => SecondaryButton(
    text: 'Langkau',
    icon: Icons.skip_next,
    borderColor: const Color(0xFF995017),
    foregroundColor: const Color(0xFF995017),
    isEnabled: !controller.isBusy,
    onPressed: () => _skip(context),
  );
}

class _PhotoSection extends StatelessWidget {
  const _PhotoSection({required this.controller, this.file});
  final SensoryActivityController controller;
  final File? file;
  @override
  Widget build(BuildContext context) {
    final url = controller.response.imageUrl;
    final hasImage = file != null || (url?.isNotEmpty ?? false);
    Widget failed(BuildContext context, Object error, StackTrace? stack) =>
        const Padding(
          padding: EdgeInsets.all(20),
          child: Text(
            'Gambar tidak dapat dimuatkan. Semak sambungan atau ambil semula.',
          ),
        );
    return SensorySection(
      title: 'Ambil gambar (pilihan):',
      child: Column(
        children: [
          if (hasImage) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: file != null
                  ? Image.file(
                      file!,
                      height: 210,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: failed,
                    )
                  : Image.network(
                      url!,
                      height: 210,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: failed,
                    ),
            ),
            const SizedBox(height: 10),
          ],
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: controller.isBusy ? null : controller.takePhoto,
              icon: const Icon(Icons.camera_alt),
              label: Text(hasImage ? 'Ambil Semula' : 'Ambil Gambar'),
            ),
          ),
          if (hasImage)
            TextButton(
              onPressed: controller.isBusy ? null : controller.removePhoto,
              child: const Text('Buang gambar'),
            ),
        ],
      ),
    );
  }
}

class _AudioSection extends StatelessWidget {
  const _AudioSection({required this.controller});
  final SensoryActivityController controller;
  String _duration(int s) =>
      '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  @override
  Widget build(BuildContext context) {
    final has =
        controller.localAudio.containsKey('hearing') ||
        (controller.response.audioUrl?.isNotEmpty ?? false);
    return SensorySection(
      title: 'Rakam bunyi (pilihan):',
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            height: 54,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                backgroundColor: const Color(0xFFE9F4FF),
                foregroundColor: AppTheme.softBlue,
              ),
              onPressed: controller.isBusy || controller.isAudioBusy
                  ? null
                  : controller.toggleRecording,
              icon: Icon(
                controller.isRecording ? Icons.stop_circle : Icons.mic,
              ),
              label: Text(
                controller.isRecording
                    ? 'Hentikan Rakaman · ${_duration(controller.recordingSeconds)}'
                    : 'Mulakan Rakaman',
                maxLines: 1,
              ),
            ),
          ),
          if (has && !controller.isRecording) ...[
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              children: [
                IconButton.filledTonal(
                  onPressed: controller.playRecording,
                  icon: Icon(
                    controller.player.playing ? Icons.pause : Icons.play_arrow,
                  ),
                ),
                IconButton.filledTonal(
                  onPressed: controller.toggleRecording,
                  icon: const Icon(Icons.refresh),
                ),
                IconButton.filledTonal(
                  onPressed: controller.deleteRecording,
                  icon: const Icon(Icons.delete_outline),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(_duration(controller.recordingSeconds)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
