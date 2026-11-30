import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:pacman_game/settings.dart';

/// Game events with their sound file and vibration.
enum GameEvent {
  dot('dot', HapticFeedback.selectionClick),
  power('power', HapticFeedback.mediumImpact),
  catchEnemy('catch', HapticFeedback.mediumImpact),
  hit('hit', HapticFeedback.heavyImpact),
  levelComplete('level_complete', HapticFeedback.heavyImpact),
  gameOver('game_over', HapticFeedback.heavyImpact);

  final String fileName;
  final Future<void> Function() vibrate;

  const GameEvent(this.fileName, this.vibrate);
}

/// Plays the actual audio. Tests replace this so they need no audio device.
abstract interface class SoundOutput {
  Future<void> prepare();
  Future<void> playEffect(GameEvent event);
  Future<void> startMusic();
  Future<void> stopMusic();
}

class SilentOutput implements SoundOutput {
  const SilentOutput();

  @override
  Future<void> prepare() async {}
  @override
  Future<void> playEffect(GameEvent event) async {}
  @override
  Future<void> startMusic() async {}
  @override
  Future<void> stopMusic() async {}
}

class DeviceSoundOutput implements SoundOutput {
  final Map<GameEvent, AudioPool> _effects = {};
  late final AudioPlayer _music = AudioPlayer();
  bool _musicLoaded = false;

  @override
  Future<void> prepare() async {
    // Without this, each effect would interrupt the music on Android. On iOS,
    // ambient audio follows the silent switch and mixes with other apps.
    await AudioPlayer.global.setAudioContext(AudioContext(
      android: const AudioContextAndroid(
        contentType: AndroidContentType.sonification,
        usageType: AndroidUsageType.game,
        audioFocus: AndroidAudioFocus.none,
      ),
      iOS: AudioContextIOS(
        category: AVAudioSessionCategory.ambient,
        options: const {},
      ),
    ));
    for (final event in GameEvent.values) {
      // Dots are collected quickly, so their sounds can overlap.
      final isDot = event == GameEvent.dot;
      _effects[event] = await AudioPool.createFromAsset(
        path: 'audio/${event.fileName}.wav',
        minPlayers: isDot ? 2 : 1,
        maxPlayers: isDot ? 4 : 2,
      );
    }
  }

  @override
  Future<void> playEffect(GameEvent event) async {
    await _effects[event]?.start();
  }

  @override
  Future<void> startMusic() async {
    if (!_musicLoaded) {
      await _music.setReleaseMode(ReleaseMode.loop);
      await _music.setVolume(0.5);
      await _music.setSource(AssetSource('audio/music.wav'));
      _musicLoaded = true;
    }
    await _music.resume();
  }

  @override
  Future<void> stopMusic() => _music.pause();
}

/// Plays sounds, music and vibration according to the player's settings.
/// Audio problems are logged and never stop the game.
class GameFeedback {
  final GameSettings settings;
  final SoundOutput output;

  AppLifecycleListener? _lifecycle;
  bool _isReady = false;
  bool _isForeground = true;
  bool _isMusicPlaying = false;
  bool _isSyncing = false;

  GameFeedback({required this.settings, required this.output});

  bool get _wantsMusic => settings.music && _isForeground;

  Future<void> start() async {
    settings.addListener(syncMusic);
    _lifecycle = AppLifecycleListener(onStateChange: (state) {
      // Inactive includes brief interruptions, such as the notification shade.
      _isForeground = state == AppLifecycleState.resumed || state == AppLifecycleState.inactive;
      syncMusic();
    });
    try {
      await output.prepare();
    } catch (error) {
      debugPrint('Some sounds could not be loaded: $error');
    }
    _isReady = true;
    await syncMusic();
  }

  void dispose() {
    settings.removeListener(syncMusic);
    _lifecycle?.dispose();
  }

  void play(GameEvent event) {
    if (!_isForeground) return;
    if (settings.vibration) event.vibrate().ignore();
    if (settings.effects && _isReady) _playEffect(event);
  }

  Future<void> _playEffect(GameEvent event) async {
    try {
      await output.playEffect(event);
    } catch (error) {
      debugPrint('Could not play ${event.fileName}: $error');
    }
  }

  /// Starts or stops the music to match the settings. Only one change runs at
  /// a time, and it repeats if the settings change in the meantime.
  Future<void> syncMusic() async {
    if (!_isReady || _isSyncing) return;
    _isSyncing = true;
    try {
      while (_isMusicPlaying != _wantsMusic) {
        final shouldPlay = _wantsMusic;
        await (shouldPlay ? output.startMusic() : output.stopMusic());
        _isMusicPlaying = shouldPlay;
      }
    } catch (error) {
      debugPrint('Could not change the music: $error');
    } finally {
      _isSyncing = false;
    }
  }
}

/// Silent until main() replaces it, which keeps tests free of audio plugins.
GameFeedback gameFeedback = GameFeedback(
  settings: GameSettings(),
  output: const SilentOutput(),
);
