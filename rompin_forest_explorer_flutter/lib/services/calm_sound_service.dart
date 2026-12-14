import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

/// Calming loops bundled with the app, so they work without internet.
enum CalmSound {
  rain('Hujan', 'Bunyi hujan yang perlahan', '🌧️', 'assets/sounds/rain.wav'),
  waves('Ombak', 'Bunyi ombak di pantai', '🌊', 'assets/sounds/waves.wav'),
  music('Muzik lembut', 'Muzik yang tenang', '🎵', 'assets/sounds/music.wav');

  const CalmSound(this.title, this.description, this.emoji, this.asset);
  final String title, description, emoji, asset;
}

/// Plays one calming sound at a time, wherever the child goes in the app.
class CalmSoundService extends ChangeNotifier {
  CalmSoundService({AudioPlayer Function()? createPlayer})
    : _createPlayer = createPlayer ?? AudioPlayer.new;

  static CalmSoundService instance = CalmSoundService();
  static const _fadeSteps = 15;

  final AudioPlayer Function() _createPlayer;
  AudioPlayer? _player;
  StreamSubscription<bool>? _playingSubscription;
  Timer? _fade;
  int _request = 0;
  bool _started = false;
  bool _active = false;
  CalmSound? _sound;
  String? _error;

  /// The sound being heard now, or null when it is quiet.
  CalmSound? get current => _active ? _sound : null;
  String? get error => _error;

  Future<void> toggle(CalmSound sound) =>
      current == sound ? stop() : play(sound);

  Future<void> play(CalmSound sound) async {
    final request = ++_request;
    _fade?.cancel();
    _started = false;
    _sound = sound;
    _active = true;
    _error = null;
    notifyListeners();
    try {
      final player = _player ??= _createPlayer();
      // Phone calls and unplugged headphones can pause the sound.
      _playingSubscription ??= player.playingStream.listen((playing) {
        if (!_started || _sound == null || playing == _active) return;
        _active = playing;
        notifyListeners();
      });
      await player.setVolume(0);
      await player.setAsset(sound.asset);
      await player.setLoopMode(LoopMode.one);
      if (request != _request) return;
      unawaited(
        player.play().catchError((Object error) => _fail(request, error)),
      );
      _started = true;
      _fadeIn(player);
    } catch (error) {
      _fail(request, error);
    }
  }

  /// Silence is immediate: a child who wants quiet should not have to wait.
  Future<void> stop() async {
    if (_sound == null) return;
    _request++;
    _fade?.cancel();
    _started = false;
    _active = false;
    _sound = null;
    notifyListeners();
    try {
      await _player?.stop();
    } catch (error) {
      debugPrint('[CalmSoundService] Stop failed: $error');
    }
  }

  void _fadeIn(AudioPlayer player) {
    var step = 0;
    _fade = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      step++;
      unawaited(
        player.setVolume(step / _fadeSteps).catchError((Object error) {}),
      );
      if (step >= _fadeSteps) timer.cancel();
    });
  }

  void _fail(int request, Object error) {
    // A newer tap replaces this one; its interruption is not a failure.
    if (request != _request) return;
    debugPrint('[CalmSoundService] Playback failed: $error');
    _fade?.cancel();
    _started = false;
    _active = false;
    _sound = null;
    _error = 'Bunyi tidak dapat dimainkan. Cuba lagi.';
    notifyListeners();
  }

  @override
  void dispose() {
    _request++;
    _fade?.cancel();
    unawaited(_playingSubscription?.cancel());
    unawaited(_player?.dispose());
    super.dispose();
  }
}
