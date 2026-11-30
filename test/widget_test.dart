import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pacman_game/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  // Opens the game from a menu page with a single dot left beside the player.
  Future<dynamic> openGameWithOneDotLeft(WidgetTester tester, {int dot = 2}) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => PacmanMaze(playerName: 'A VERY LONG PLAYER NAME'),
            ),
          ),
          child: const Text('MENU'),
        ),
      ),
    ));
    await tester.tap(find.text('MENU'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    final dynamic game = tester.state(find.byType(PacmanMaze));
    game.restartGame();
    for (final row in game.mazeLayout) {
      for (int col = 0; col < row.length; col++) {
        if (row[col] != 1) row[col] = 0;
      }
    }
    game.mazeLayout[1][2] = dot;
    return game;
  }

  Future<void> settleDialog(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> closeGame(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
    expect(tester.takeException(), isNull);
  }

  test('enemies get harder each level up to a limit', () {
    expect(enemyMoveInterval(1), 350);
    expect(enemyMoveInterval(2), 320);
    expect(enemyMoveInterval(100), 140);
    expect(enemyRandomMoveChance(1), 0.2);
    expect(enemyRandomMoveChance(2), lessThan(0.2));
    expect(enemyRandomMoveChance(100), 0.05);
  });

  testWidgets('clearing the maze starts the next level and keeps progress', (tester) async {
    final game = await openGameWithOneDotLeft(tester);
    game.lives = 2;
    // Winning takes priority when an enemy is on the last dot.
    game.ghostPositions[0] = const Offset(2, 1);
    game.movePlayer(0, 1);
    await settleDialog(tester);

    expect(find.text('LEVEL 1 COMPLETE!'), findsOneWidget);
    expect(game.lives, 2);

    // The board stays frozen and the back button cannot dismiss the dialog.
    final enemies = List<Offset>.from(game.ghostPositions);
    game.movePlayer(0, 1);
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(seconds: 1));
    expect(game.playerCol, 2);
    expect(game.ghostPositions, enemies);
    expect(find.text('LEVEL 1 COMPLETE!'), findsOneWidget);

    await tester.tap(find.text('NEXT LEVEL'));
    await tester.pump();
    expect(game.level, 2);
    expect(game.score, 10);
    expect(game.lives, 2);
    expect(game.isLevelComplete, isFalse);
    expect(game.mazeLayout, game.initialLayout);
    expect([game.playerRow, game.playerCol], [1, 1]);

    // Level 2 enemies move at 320 ms, before the level 1 interval of 350 ms.
    final starts = List<Offset>.from(game.ghostPositions);
    await tester.pump(const Duration(milliseconds: 319));
    expect(game.ghostPositions, starts);
    await tester.pump(const Duration(milliseconds: 1));
    expect(game.ghostPositions, isNot(starts));

    game.restartGame();
    expect(game.level, 1);
    expect(game.score, 0);
    expect(game.lives, 3);
    await closeGame(tester);
  });

  testWidgets('a remaining big dot prevents level completion', (tester) async {
    final game = await openGameWithOneDotLeft(tester);
    game.mazeLayout[1][3] = 3;
    game.movePlayer(0, 1);
    expect(game.isLevelComplete, isFalse);
    game.movePlayer(0, 1);
    expect(game.isLevelComplete, isTrue);
    expect(game.score, 60);
    await settleDialog(tester);
    await closeGame(tester);
  });

  testWidgets('main menu leaves the game and stops its timers', (tester) async {
    final game = await openGameWithOneDotLeft(tester, dot: 3);
    game.movePlayer(0, 1);
    await settleDialog(tester);
    await tester.tap(find.text('MAIN MENU'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(PacmanMaze), findsNothing);
    expect(find.text('MENU'), findsOneWidget);
    await closeGame(tester);
  });

  testWidgets('enemies turn around at dead ends', (tester) async {
    final game = await openGameWithOneDotLeft(tester);
    game.ghostPositions[0] = const Offset(1, 15);
    game.ghostDirections[0] = const Offset(-1, 0);
    game.moveGhosts();
    expect(game.ghostPositions[0], const Offset(2, 15));
    await closeGame(tester);
  });

  test('power mode gets shorter each level down to a limit', () {
    expect(powerDuration(1), 8000);
    expect(powerDuration(2), 7500);
    expect(powerDuration(100), 4000);
  });

  // Starts power mode with the player at row 1, column 2. A far-off dot keeps
  // the level going, and the enemies are kept away from the player.
  Future<dynamic> openPoweredGame(WidgetTester tester) async {
    final game = await openGameWithOneDotLeft(tester, dot: 3);
    game.mazeLayout[25][26] = 2;
    game.movePlayer(0, 1);
    await tester.pump();
    return game;
  }

  testWidgets('a big dot starts a countdown that expires and can be refreshed', (tester) async {
    final game = await openPoweredGame(tester);
    expect(game.score, 50);
    expect(game.powerRemaining, 8000);
    expect(find.text('POWER 8s'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    expect(game.powerRemaining, inInclusiveRange(4900, 5100));
    game.mazeLayout[game.playerRow][game.playerCol + 1] = 3;
    game.movePlayer(0, 1);
    expect(game.powerRemaining, 8000);

    game.isPaused = true;
    await tester.pump(const Duration(seconds: 2));
    expect(game.powerRemaining, 8000);
    game.isPaused = false;

    for (int i = 0; i < 81; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(game.isPowered, isFalse);
    expect(find.textContaining('POWER'), findsNothing);
    await closeGame(tester);
  });

  testWidgets('a caught enemy scores once, goes offline, then returns', (tester) async {
    final game = await openPoweredGame(tester);
    game.ghostPositions[0] = const Offset(2, 1);
    game.checkCollisions();
    game.checkCollisions();
    expect(game.score, 50 + enemyCatchBonus);
    expect(game.lives, 3);
    expect(game.ghostPositions[0], const Offset(1, 13));
    expect(game.enemyOfflineTime[0], 8000 + enemyRebootTime);

    // Offline enemies do not move or hurt the player, even without power.
    game.powerRemaining = 0;
    game.moveGhosts();
    expect(game.ghostPositions[0], const Offset(1, 13));
    game.playerRow = 13;
    game.playerCol = 1;
    game.ghostPositions[1] = const Offset(14, 19);
    game.ghostPositions[2] = const Offset(26, 7);
    game.checkCollisions();
    expect(game.lives, 3);

    game.enemyOfflineTime[0] = 100;
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.enemyOfflineTime[0], 0);
    game.ghostPositions[0] = Offset(game.playerCol.toDouble(), game.playerRow.toDouble());
    game.checkCollisions();
    expect(game.lives, 2);
    await closeGame(tester);
  });

  testWidgets('catching works during the safe time after a hit', (tester) async {
    final game = await openGameWithOneDotLeft(tester, dot: 3);
    game.mazeLayout[25][26] = 2;
    game.handleGhostCollision();
    game.movePlayer(0, 1);
    game.ghostPositions[0] = const Offset(2, 1);
    game.checkCollisions();
    expect(game.lives, 2);
    expect(game.score, 50 + enemyCatchBonus);
    await closeGame(tester);
  });

  testWidgets('enemies run away during power mode', (tester) async {
    final game = await openPoweredGame(tester);
    // Only one enemy move in five is random at level 1, so most moves from
    // this corridor must lead away from the player, including turning back.
    int movedAway = 0;
    for (int i = 0; i < 200; i++) {
      game.playerRow = 5;
      game.playerCol = 5;
      game.ghostPositions[0] = const Offset(8, 5);
      game.ghostDirections[0] = const Offset(-1, 0);
      game.ghostPositions[1] = const Offset(14, 19);
      game.ghostPositions[2] = const Offset(26, 7);
      game.moveGhosts();
      if (game.ghostPositions[0] == const Offset(9, 5)) movedAway++;
    }
    expect(movedAway, greaterThan(140));
    await closeGame(tester);
  });

  testWidgets('restarting and starting a level clear power mode', (tester) async {
    final game = await openPoweredGame(tester);
    game.enemyOfflineTime[0] = 5000;
    game.startNextLevel();
    expect(game.isPowered, isFalse);
    expect(game.enemyOfflineTime, [0, 0, 0]);

    game.powerRemaining = 5000;
    game.enemyOfflineTime[0] = 5000;
    game.restartGame();
    expect(game.isPowered, isFalse);
    expect(game.enemyOfflineTime, [0, 0, 0]);
    await closeGame(tester);
  });
}
