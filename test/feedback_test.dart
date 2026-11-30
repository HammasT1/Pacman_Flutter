import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pacman_game/game_feedback.dart';
import 'package:pacman_game/main.dart';
import 'package:pacman_game/settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeOutput implements SoundOutput {
  final List<GameEvent> effects = [];
  final List<String> music = [];
  bool fails = false;
  Completer<void>? startGate;

  void _check() {
    if (fails) throw StateError('No audio device');
  }

  @override
  Future<void> prepare() async => _check();

  @override
  Future<void> playEffect(GameEvent event) async {
    _check();
    effects.add(event);
  }

  @override
  Future<void> startMusic() async {
    _check();
    music.add('start');
    await startGate?.future;
  }

  @override
  Future<void> stopMusic() async {
    _check();
    music.add('stop');
  }
}

void main() {
  late FakeOutput output;
  late GameSettings settings;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    output = FakeOutput();
    settings = GameSettings();
    final original = gameFeedback;
    gameFeedback = GameFeedback(settings: settings, output: output);
    addTearDown(() {
      gameFeedback.dispose();
      gameFeedback = original;
    });
  });

  List<String> recordVibrations(WidgetTester tester) {
    final vibrations = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') vibrations.add(call.arguments as String);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));
    return vibrations;
  }

  test('settings default to on and are saved', () async {
    await settings.load();
    expect([settings.music, settings.effects, settings.vibration], [true, true, true]);
    await settings.update(music: false, vibration: false);

    await (await SharedPreferences.getInstance()).reload();
    final reloaded = GameSettings();
    await reloaded.load();
    expect([reloaded.music, reloaded.effects, reloaded.vibration], [false, true, false]);
  });

  test('every sound file is bundled', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final name in [...GameEvent.values.map((e) => e.fileName), 'music']) {
      final data = await rootBundle.load('assets/audio/$name.wav');
      expect(data.lengthInBytes, greaterThan(1000), reason: name);
    }
  });

  testWidgets('each setting controls only its own feedback', (tester) async {
    final vibrations = recordVibrations(tester);
    await gameFeedback.start();
    expect(output.music, ['start']);

    settings.update(effects: false);
    gameFeedback.play(GameEvent.dot);
    await tester.pump();
    expect(output.effects, isEmpty);
    expect(vibrations, hasLength(1));

    settings.update(effects: true, vibration: false);
    gameFeedback.play(GameEvent.power);
    await tester.pump();
    expect(output.effects, [GameEvent.power]);
    expect(vibrations, hasLength(1));
    expect(output.music, ['start']);

    settings.update(music: false);
    await tester.pump();
    expect(output.music, ['start', 'stop']);
  });

  testWidgets('turning music off while it is starting still stops it', (tester) async {
    output.startGate = Completer<void>();
    final starting = gameFeedback.start();
    await tester.pump();
    settings.update(music: false);
    output.startGate!.complete();
    await starting;
    expect(output.music, ['start', 'stop']);
  });

  testWidgets('everything is quiet while the app is in the background', (tester) async {
    final vibrations = recordVibrations(tester);
    await gameFeedback.start();
    for (final state in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    gameFeedback.play(GameEvent.hit);
    await tester.pump();
    expect(output.music, ['start', 'stop']);
    expect(output.effects, isEmpty);
    expect(vibrations, isEmpty);

    for (final state in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    expect(output.music, ['start', 'stop', 'start']);
  });

  testWidgets('audio errors do not reach the game and music can be retried', (tester) async {
    output.fails = true;
    await gameFeedback.start();
    gameFeedback.play(GameEvent.dot);
    await tester.pump();
    expect(tester.takeException(), isNull);

    output.fails = false;
    await gameFeedback.syncMusic();
    expect(output.music, ['start']);
  });

  testWidgets('the settings screen changes and shows the settings', (tester) async {
    await tester.pumpWidget(PacmanApp());
    await tester.tap(find.text('SETTINGS'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.text('Music'));
    await tester.tap(find.text('Vibration'));
    await tester.pump(const Duration(seconds: 1));
    expect([settings.music, settings.effects, settings.vibration], [false, true, false]);
    final switches = tester.widgetList<SwitchListTile>(find.byType(SwitchListTile));
    expect(switches.map((s) => s.value), [false, true, false]);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('game events play the matching sounds', (tester) async {
    await gameFeedback.start();
    await tester.pumpWidget(MaterialApp(home: PacmanMaze(playerName: 'SAM')));
    final dynamic game = tester.state(find.byType(PacmanMaze));
    game.mazeLayout[1][2] = 2;
    game.mazeLayout[1][3] = 3;
    game.movePlayer(0, 1);
    game.movePlayer(0, 1);
    game.ghostPositions[0] = const Offset(3, 1);
    game.checkCollisions();
    game.handleGhostCollision();
    game.lives = 1;
    game.handleGhostCollision();
    game.showLevelCompleteDialog();
    await tester.pump();
    expect(output.effects, [
      GameEvent.dot,
      GameEvent.power,
      GameEvent.catchEnemy,
      GameEvent.hit,
      GameEvent.gameOver,
      GameEvent.levelComplete,
    ]);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
  });
}
