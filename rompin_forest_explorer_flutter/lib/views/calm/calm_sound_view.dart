import 'package:flutter/material.dart';

import '../../services/calm_sound_service.dart';
import '../../theme/app_theme.dart';

const _calmBlue = Color(0xFFE3EFF8);
const _calmInk = Color(0xFF17496B);

/// Always in the same place above the child's tabs, in every activity.
class CalmSoundBar extends StatelessWidget {
  const CalmSoundBar({super.key});

  @override
  Widget build(BuildContext context) {
    final service = CalmSoundService.instance;
    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        final sound = service.current;
        return Material(
          color: sound == null ? _calmBlue : _calmInk,
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            height: 50,
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    button: true,
                    child: InkWell(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const CalmSoundView(),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            children: [
                              Icon(
                                sound == null
                                    ? Icons.headphones_rounded
                                    : Icons.volume_up_rounded,
                                color: sound == null ? _calmInk : Colors.white,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                sound?.title ?? 'Bunyi Tenang',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: sound == null
                                      ? _calmInk
                                      : Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (sound != null)
                  TextButton.icon(
                    onPressed: service.stop,
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      minimumSize: const Size(96, 50),
                    ),
                    icon: const Icon(Icons.stop_circle_rounded),
                    label: const Text('Henti'),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Three large choices and nothing that moves.
class CalmSoundView extends StatelessWidget {
  const CalmSoundView({super.key});

  @override
  Widget build(BuildContext context) {
    final service = CalmSoundService.instance;
    return Scaffold(
      backgroundColor: const Color(0xFFF0F6FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF0F6FA),
        title: const Text('Bunyi Tenang'),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: service,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              const Text(
                'Tarik nafas perlahan-lahan.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 26,
                  height: 1.2,
                  fontWeight: FontWeight.w900,
                  color: _calmInk,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Pilih satu bunyi. Tekan sekali lagi untuk berhenti.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 17, color: AppTheme.secondaryText),
              ),
              const SizedBox(height: 22),
              for (final sound in CalmSound.values) ...[
                _SoundCard(
                  sound: sound,
                  playing: service.current == sound,
                  onTap: () => service.toggle(sound),
                ),
                const SizedBox(height: 14),
              ],
              if (service.error != null)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    service.error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppTheme.error),
                  ),
                ),
              const SizedBox(height: 8),
              const Text(
                'Kalau rasa takut, duduk dekat fasilitator kamu.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: _calmInk,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SoundCard extends StatelessWidget {
  const _SoundCard({
    required this.sound,
    required this.playing,
    required this.onTap,
  });
  final CalmSound sound;
  final bool playing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ink = playing ? Colors.white : _calmInk;
    return Semantics(
      button: true,
      selected: playing,
      child: Material(
        color: playing ? _calmInk : Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusHero),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 120),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 72,
                      height: 72,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: _calmBlue,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        sound.emoji,
                        textScaler: TextScaler.noScaling,
                        style: const TextStyle(fontSize: 38),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sound.title,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: ink,
                          ),
                        ),
                        Text(
                          playing ? 'Sedang dimainkan' : sound.description,
                          style: TextStyle(
                            fontSize: 16,
                            color: playing
                                ? Colors.white
                                : AppTheme.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Icon(
                    playing
                        ? Icons.stop_circle_rounded
                        : Icons.play_circle_fill_rounded,
                    size: 52,
                    color: ink,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
