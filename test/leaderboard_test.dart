import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pacman_game/leaderboard.dart';
import 'package:pacman_game/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

ScoreEntry entry(String name, int score) => ScoreEntry(name: name, score: score, level: 1);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> settle(WidgetTester tester) async {
    for (int i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<dynamic> startGame(WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(PacmanApp());
    await tester.enterText(find.byType(TextField), '  sam  ');
    await tester.tap(find.text('INSERT COIN'));
    await settle(tester);
    return tester.state(find.byType(PacmanMaze));
  }

  Future<void> closeApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
    expect(tester.takeException(), isNull);
  }

  test('keeps the ten best scores in order and returns ranks', () async {
    for (int i = 1; i <= 10; i++) {
      expect(await Leaderboard.add(entry('P$i', i * 100)), 1);
    }
    expect(await Leaderboard.add(entry('LOW', 50)), isNull);
    expect(await Leaderboard.add(entry('TIED LAST', 100)), isNull);
    expect(await Leaderboard.add(entry('TIED FIRST', 1000)), 2);

    // Read from storage again instead of the in-memory copy.
    await (await SharedPreferences.getInstance()).reload();
    final scores = await Leaderboard.load();
    expect(scores.map((e) => e.score), [1000, 1000, 900, 800, 700, 600, 500, 400, 300, 200]);
    expect(scores[0].name, 'P10');
    expect(scores[1].name, 'TIED FIRST');
  });

  test('ignores zero scores and keeps scores saved at the same time', () async {
    expect(await Leaderboard.add(entry('ZERO', 0)), isNull);
    await Future.wait([
      Leaderboard.add(entry('A', 10)),
      Leaderboard.add(entry('B', 20)),
    ]);
    expect((await Leaderboard.load()).map((e) => e.name), ['B', 'A']);
  });

  test('skips damaged entries', () async {
    SharedPreferences.setMockInitialValues({
      Leaderboard.storageKey: ['not json', '[]', '{"name":"X","score":"9"}', entry('OK', 30).encode()],
    });
    expect((await Leaderboard.load()).map((e) => e.name), ['OK']);
  });

  testWidgets('the menu opens an empty leaderboard', (tester) async {
    await tester.pumpWidget(PacmanApp());
    await tester.tap(find.text('TOP 10'));
    await settle(tester);
    expect(find.textContaining('No scores yet'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('game over saves once and shows the rank', (tester) async {
    final game = await startGame(tester);
    game.score = 500;
    game.level = 3;
    game.lives = 1;
    game.handleGhostCollision();
    await settle(tester);
    expect(find.text('TOP 10 SCORE: #1'), findsOneWidget);

    // The back button cannot leave the player on a frozen board.
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('GAME OVER'), findsOneWidget);

    await tester.tap(find.text('MAIN MENU'));
    await settle(tester);
    expect(find.byType(PacmanMaze), findsNothing);
    await tester.tap(find.text('TOP 10'));
    await settle(tester);
    expect(find.text('SAM'), findsOneWidget);
    expect(find.text('500'), findsOneWidget);
    expect(find.text('LEVEL 3'), findsOneWidget);
    expect(await Leaderboard.load(), hasLength(1));
    await closeApp(tester);
  });

  testWidgets('a retry is saved as a new run, including when quitting with back', (tester) async {
    final game = await startGame(tester);
    game.score = 500;
    game.lives = 1;
    game.handleGhostCollision();
    await settle(tester);
    await tester.tap(find.text('RETRY'));
    await settle(tester);

    game.score = 700;
    await tester.binding.handlePopRoute();
    expect(game.isGameOver, isTrue);
    await settle(tester);
    expect(find.byType(PacmanMaze), findsNothing);
    expect((await Leaderboard.load()).map((e) => e.score), [700, 500]);
    await closeApp(tester);
  });

  testWidgets('quitting from the win screen saves the score', (tester) async {
    final game = await startGame(tester);
    game.score = 900;
    game.isLevelComplete = true;
    game.showLevelCompleteDialog();
    await settle(tester);
    await tester.tap(find.text('MAIN MENU'));
    await settle(tester);
    expect((await Leaderboard.load()).map((e) => e.score), [900]);
    await closeApp(tester);
  });
}
