import 'package:flutter/material.dart';
import 'package:flutter_joystick/flutter_joystick.dart';
import 'dart:async';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:pacman_game/game_feedback.dart';
import 'package:pacman_game/leaderboard.dart';
import 'package:pacman_game/settings.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp])
      .then((_) async {
    final settings = GameSettings();
    await settings.load();
    gameFeedback = GameFeedback(settings: settings, output: DeviceSoundOutput());
    runApp(PacmanApp());
    // Sounds load in the background so they do not delay the start screen.
    gameFeedback.start();
  });
}

class PacmanApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pacman Neon Arcade',
      theme: ThemeData.dark().copyWith(
        primaryColor: Colors.blue[800],
        scaffoldBackgroundColor: Colors.black,
      ),
      home: StartScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class StartScreen extends StatefulWidget {
  @override
  _StartScreenState createState() => _StartScreenState();
}

class _StartScreenState extends State<StartScreen> with SingleTickerProviderStateMixin {
  final TextEditingController _nameController = TextEditingController();
  bool _showInstructions = false;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          // FIXED: changed radialGradient to gradient
          gradient: RadialGradient(
            center: Alignment.center,
            radius: 1.5,
            colors: [Color(0xFF001233), Colors.black],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedBuilder(
                  animation: _pulseController,
                  builder: (context, child) {
                    return Text(
                      'PACMAN',
                      style: TextStyle(
                        fontSize: 64,
                        fontWeight: FontWeight.bold,
                        color: Colors.yellow,
                        letterSpacing: 8,
                        shadows: [
                          Shadow(
                            blurRadius: 10 + (15 * _pulseController.value),
                            color: Colors.yellowAccent.withOpacity(0.8),
                          ),
                          Shadow(
                            blurRadius: 30 * _pulseController.value,
                            color: Colors.orangeAccent,
                          ),
                        ],
                      ),
                    );
                  },
                ),
                SizedBox(height: 50),
                if (!_showInstructions) ...[
                  Container(
                    width: 280,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: TextField(
                      controller: _nameController,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white, fontSize: 18),
                      decoration: InputDecoration(
                        hintText: 'ENTER PLAYER NAME',
                        hintStyle: TextStyle(color: Colors.grey[600], fontSize: 14),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        enabledBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: Colors.blue.withOpacity(0.5)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: Colors.yellow),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 30),
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => PacmanMaze(
                            playerName: _nameController.text.trim().isEmpty
                                ? 'PLAYER 1'
                                : _nameController.text.trim().toUpperCase(),
                          ),
                        ),
                      );
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 50, vertical: 15),
                      decoration: BoxDecoration(
                        color: Colors.yellow,
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                          BoxShadow(color: Colors.yellow.withOpacity(0.5), blurRadius: 20)
                        ],
                      ),
                      child: Text(
                        'INSERT COIN',
                        style: TextStyle(fontSize: 20, color: Colors.black, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
                SizedBox(height: 20),
                if (!_showInstructions)
                  TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const LeaderboardScreen()),
                    ),
                    child: Text(
                      'TOP 10',
                      style: TextStyle(color: Colors.yellow, fontWeight: FontWeight.bold),
                    ),
                  ),
                if (!_showInstructions)
                  TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => SettingsScreen(settings: gameFeedback.settings),
                      ),
                    ),
                    child: Text(
                      'SETTINGS',
                      style: TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold),
                    ),
                  ),
                TextButton(
                  onPressed: () {
                    setState(() => _showInstructions = !_showInstructions);
                  },
                  child: Text(
                    _showInstructions ? 'BACK' : 'HOW TO PLAY',
                    style: TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold),
                  ),
                ),
                if (_showInstructions)
                  Container(
                    width: 320,
                    margin: EdgeInsets.all(20),
                    padding: EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.8),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.blueAccent),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Text(
                            'MISSION BRIEF',
                            style: TextStyle(color: Colors.yellow, fontSize: 20, fontWeight: FontWeight.bold),
                          ),
                        ),
                        SizedBox(height: 15),
                        // FIXED: changed Icons.joypad to Icons.videogame_asset
                        instructionRow(Icons.videogame_asset, "Use joystick to navigate the maze."),
                        instructionRow(Icons.circle, "Eat all dots to increase score."),
                        instructionRow(Icons.warning, "Avoid the deadly ghosts!"),
                        instructionRow(Icons.stars, "Big dots power you up: catch marked enemies for bonus points."),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget instructionRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, color: Colors.blueAccent, size: 18),
          SizedBox(width: 12),
          Expanded(child: Text(text, style: TextStyle(color: Colors.white70, fontSize: 14))),
        ],
      ),
    );
  }
}

/// Delay between enemy moves. Lower is faster, down to a playable minimum.
int enemyMoveInterval(int level) => max(140, 350 - (level - 1) * 30);

/// Chance that an enemy moves randomly instead of chasing the player.
double enemyRandomMoveChance(int level) => max(0.05, 0.2 - (level - 1) * 0.03);

/// How long power mode lasts. It gets shorter each level, down to a minimum.
int powerDuration(int level) => max(4000, 8000 - (level - 1) * 500);

/// Points for catching an enemy during power mode.
const int enemyCatchBonus = 150;

/// How long a caught enemy stays offline after the current power mode ends.
const int enemyRebootTime = 2000;

class PacmanMaze extends StatefulWidget {
  final String playerName;
  PacmanMaze({required this.playerName});

  @override
  _PacmanMazeState createState() => _PacmanMazeState();
}

class _PacmanMazeState extends State<PacmanMaze> {
  final int rowCount = 29;
  final int colCount = 28;
  int playerRow = 1;
  int playerCol = 1;
  int prevRow = 1;
  int prevCol = 1;
  int score = 0;
  int lives = 3;
  int level = 1;
  bool isGameOver = false;
  bool isLevelComplete = false;
  bool isPaused = false;
  bool _scoreSaved = false;
  double _mouthAngle = 0.3;
  // Power and offline times are in milliseconds and only count down during play.
  int powerRemaining = 0;
  List<int> enemyOfflineTime = [0, 0, 0];
  bool get isPowered => powerRemaining > 0;
  Timer? _powerTimer;
  Timer? _enemyTimer;
  Timer? _animationTimer;
  bool _isInvulnerable = false;
  Timer? _invulnerabilityTimer;

  List<List<int>> initialLayout = [];
  List<List<int>> mazeLayout = [
    [1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1],
    [1,2,2,2,2,2,2,2,2,2,2,2,1,1,2,2,2,2,2,2,2,2,2,2,2,2,2,1],
    [1,2,1,1,1,1,2,1,1,1,1,2,1,1,2,1,1,1,1,2,1,1,1,1,2,1,2,1],
    [1,3,1,0,0,1,2,1,0,0,1,2,1,1,2,1,0,0,1,2,1,0,0,1,2,1,3,1],
    [1,2,1,1,1,1,2,1,1,1,1,2,1,1,2,1,1,1,1,2,1,1,1,1,2,1,2,1],
    [1,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,1],
    [1,2,1,1,1,1,2,1,1,1,1,2,1,1,2,1,1,1,1,2,1,1,1,1,2,1,2,1],
    [1,2,1,0,0,1,2,1,0,0,0,2,0,0,2,0,0,0,1,2,1,0,0,1,2,1,2,1],
    [1,2,1,1,1,1,2,1,1,1,1,1,1,1,1,1,1,1,1,2,1,1,1,1,2,1,2,1],
    [1,2,2,2,2,2,2,2,2,2,2,1,1,1,1,1,2,2,2,2,2,2,2,2,2,2,2,1],
    [1,2,1,1,1,1,2,1,1,1,2,1,1,1,1,1,2,1,1,1,2,1,1,1,1,2,1,1],
    [1,2,1,0,0,0,2,1,2,2,2,2,2,2,2,2,2,0,0,0,2,0,0,1,2,1,0,1],
    [1,2,1,1,1,1,2,1,1,1,2,1,1,1,1,1,2,1,1,1,2,1,1,1,2,1,1,1],
    [1,2,2,2,2,2,2,2,2,2,2,1,1,1,1,1,2,2,2,2,2,2,2,2,2,2,2,1],
    [1,1,1,1,1,1,2,1,1,1,2,1,1,0,0,1,2,1,1,1,2,1,1,1,1,1,1,1],
    [1,3,2,0,2,0,2,1,0,0,2,2,0,2,2,0,2,0,0,1,2,0,2,0,2,2,3,1],
    [1,1,1,1,1,1,2,1,1,1,2,1,1,1,1,1,2,1,1,1,2,1,1,1,1,1,1,1],
    [1,2,2,2,2,2,2,2,2,2,2,1,1,1,1,1,2,2,2,2,2,2,2,2,2,2,2,1],
    [1,2,1,1,1,1,2,1,1,1,2,1,1,1,1,1,2,1,1,1,2,1,1,1,1,2,1,1],
    [1,2,1,0,0,0,2,1,0,0,0,2,0,2,2,0,2,0,0,0,2,0,0,1,2,1,0,1],
    [1,2,1,1,1,1,2,1,1,1,2,1,1,1,1,1,2,1,1,1,2,1,1,1,2,1,1,1],
    [1,2,2,2,2,2,2,2,2,2,2,1,1,1,1,1,2,2,2,2,2,2,2,2,2,2,2,1],
    [1,0,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,0,1],
    [1,2,2,2,2,2,2,2,2,2,2,2,1,1,2,2,2,2,2,2,2,2,2,2,2,2,2,1],
    [1,2,1,1,1,1,1,1,1,1,1,2,1,1,2,1,1,1,1,1,1,1,1,1,1,1,2,1],
    [1,3,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,3,1],
    [1,0,1,1,1,0,1,1,1,1,1,1,1,0,1,1,1,1,1,1,0,1,1,1,1,1,0,1],
    [1,2,0,2,0,2,0,1,0,2,0,2,2,0,1,2,0,2,0,2,0,2,0,0,2,2,0,1],
    [1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1],
  ];

  static const List<Offset> _enemyStartPositions = [Offset(1, 13), Offset(14, 19), Offset(26, 7)];
  static const List<Offset> _enemyStartDirections = [Offset(0, 1), Offset(0, -1), Offset(1, 0)];

  List<Offset> ghostPositions = [..._enemyStartPositions];
  List<Offset> ghostDirections = [..._enemyStartDirections];

  @override
  void initState() {
    super.initState();
    initialLayout = mazeLayout.map((row) => [...row]).toList();
    // Try again in case the music could not start earlier.
    gameFeedback.syncMusic();
    _startEnemyTimer();
    _powerTimer = Timer.periodic(Duration(milliseconds: 100), (timer) => _tickPower(100));
    _animationTimer = Timer.periodic(Duration(milliseconds: 150), (timer) {
      if (!isPaused) setState(() => _mouthAngle = _mouthAngle == 0.3 ? 0.05 : 0.3);
    });
  }

  void _startEnemyTimer() {
    _enemyTimer?.cancel();
    _enemyTimer = Timer.periodic(Duration(milliseconds: enemyMoveInterval(level)), (timer) {
      if (!isGameOver && !isPaused && !isLevelComplete) moveGhosts();
    });
  }

  void _tickPower(int elapsed) {
    if (isPaused || isGameOver || isLevelComplete) return;
    if (!isPowered && enemyOfflineTime.every((time) => time == 0)) return;
    setState(() {
      powerRemaining = max(0, powerRemaining - elapsed);
      for (int i = 0; i < enemyOfflineTime.length; i++) {
        enemyOfflineTime[i] = max(0, enemyOfflineTime[i] - elapsed);
      }
    });
  }

  void _catchEnemy(int i) {
    gameFeedback.play(GameEvent.catchEnemy);
    score += enemyCatchBonus;
    ghostPositions[i] = _enemyStartPositions[i];
    ghostDirections[i] = _enemyStartDirections[i];
    enemyOfflineTime[i] = powerRemaining + enemyRebootTime;
  }

  void _resetPositions() {
    powerRemaining = 0;
    enemyOfflineTime = [0, 0, 0];
    playerRow = 1; playerCol = 1; prevRow = 1; prevCol = 1;
    ghostPositions = [..._enemyStartPositions];
    ghostDirections = [..._enemyStartDirections];
  }

  void _resetBoard() {
    _invulnerabilityTimer?.cancel();
    _isInvulnerable = false;
    mazeLayout = initialLayout.map((row) => [...row]).toList();
    _resetPositions();
  }

  @override
  void dispose() {
    _powerTimer?.cancel();
    _enemyTimer?.cancel();
    _animationTimer?.cancel();
    _invulnerabilityTimer?.cancel();
    super.dispose();
  }

  void moveGhosts() {
    setState(() {
      for (int i = 0; i < ghostPositions.length; i++) {
        if (enemyOfflineTime[i] > 0) continue;
        int currentRow = ghostPositions[i].dy.toInt();
        int currentCol = ghostPositions[i].dx.toInt();
        List<Offset> possibleDirections = [Offset(0, -1), Offset(0, 1), Offset(-1, 0), Offset(1, 0)];
        // Enemies only turn back on themselves when running away.
        if (!isPowered) {
          possibleDirections.removeWhere((dir) => dir.dx == -ghostDirections[i].dx && dir.dy == -ghostDirections[i].dy);
        }

        List<Offset> validMoves = possibleDirections.where((dir) {
          int newRow = currentRow + dir.dy.toInt();
          int newCol = currentCol + dir.dx.toInt();
          return (newRow >= 0 && newRow < mazeLayout.length && newCol >= 0 && newCol < mazeLayout[0].length && mazeLayout[newRow][newCol] != 1);
        }).toList();

        // Turn around at dead ends so enemies never get stuck.
        if (validMoves.isEmpty) validMoves.add(-ghostDirections[i]);

        Offset newDirection;
        if (Random().nextDouble() < enemyRandomMoveChance(level)) {
          newDirection = validMoves[Random().nextInt(validMoves.length)];
        } else {
          Offset bestDirection = validMoves[0];
          double bestDistance = isPowered ? -1 : double.infinity;
          for (var dir in validMoves) {
            int newRow = currentRow + dir.dy.toInt();
            int newCol = currentCol + dir.dx.toInt();
            double distance = sqrt(pow(playerRow - newRow, 2) + pow(playerCol - newCol, 2));
            if (isPowered ? distance > bestDistance : distance < bestDistance) {
              bestDistance = distance;
              bestDirection = dir;
            }
          }
          newDirection = bestDirection;
        }
        ghostPositions[i] = Offset(currentCol.toDouble() + newDirection.dx, currentRow.toDouble() + newDirection.dy);
        ghostDirections[i] = newDirection;
      }
      checkCollisions();
    });
  }

  void checkCollisions() {
    if (_isInvulnerable && !isPowered) return;
    for (int i = 0; i < ghostPositions.length; i++) {
      if (enemyOfflineTime[i] > 0) continue;
      double distance = sqrt(pow(ghostPositions[i].dx - playerCol, 2) + pow(ghostPositions[i].dy - playerRow, 2));
      if (distance < 0.8) {
        if (isPowered) {
          _catchEnemy(i);
          continue;
        }
        handleGhostCollision();
        break;
      }
    }
  }

  void handleGhostCollision() {
    setState(() {
      lives--;
      gameFeedback.play(lives <= 0 ? GameEvent.gameOver : GameEvent.hit);
      _isInvulnerable = true;
      _invulnerabilityTimer?.cancel();
      _invulnerabilityTimer = Timer(Duration(seconds: 3), () => setState(() => _isInvulnerable = false));
      if (lives <= 0) {
        isGameOver = true;
        showGameOverDialog();
      } else {
        _resetPositions();
      }
    });
  }

  void movePlayer(int dRow, int dCol) {
    if (isPaused || isGameOver || isLevelComplete) return;
    final newRow = playerRow + dRow;
    final newCol = playerCol + dCol;
    if (newRow >= 0 && newRow < mazeLayout.length && newCol >= 0 && newCol < mazeLayout[0].length && mazeLayout[newRow][newCol] != 1) {
      setState(() {
        prevRow = playerRow; prevCol = playerCol;
        playerRow = newRow; playerCol = newCol;
        if (mazeLayout[playerRow][playerCol] == 2) {
          mazeLayout[playerRow][playerCol] = 0;
          score += 10;
          gameFeedback.play(GameEvent.dot);
        } else if (mazeLayout[playerRow][playerCol] == 3) {
          mazeLayout[playerRow][playerCol] = 0;
          score += 50;
          powerRemaining = powerDuration(level);
          gameFeedback.play(GameEvent.power);
        }
        // Clearing the maze wins the level, even if an enemy is on the last dot.
        isLevelComplete = !mazeLayout.any((row) => row.any((cell) => cell == 2 || cell == 3));
        if (!isLevelComplete) checkCollisions();
      });
      if (isLevelComplete) showLevelCompleteDialog();
    }
  }

  void showLevelCompleteDialog() {
    gameFeedback.play(GameEvent.levelComplete);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => PopScope(
        canPop: false,
        child: AlertDialog(
          backgroundColor: Color(0xFF1A1A1A),
          shape: RoundedRectangleBorder(side: BorderSide(color: Colors.greenAccent), borderRadius: BorderRadius.circular(15)),
          title: Text("LEVEL $level COMPLETE!", style: TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold)),
          content: Text("SCORE: $score\nLIVES LEFT: $lives", style: TextStyle(color: Colors.white, fontSize: 20)),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                Navigator.of(context).pop();
              },
              child: Text("MAIN MENU", style: TextStyle(color: Colors.white70)),
            ),
            TextButton(
              onPressed: () { Navigator.of(dialogContext).pop(); startNextLevel(); },
              child: Text("NEXT LEVEL", style: TextStyle(color: Colors.yellow, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  void startNextLevel() {
    setState(() {
      level++;
      isLevelComplete = false;
      _resetBoard();
    });
    _startEnemyTimer();
  }

  /// Saves this run's score once. Returns its leaderboard rank, if it has one.
  Future<int?> _saveScore() {
    if (_scoreSaved) return Future.value(null);
    _scoreSaved = true;
    final result = Leaderboard.add(
      ScoreEntry(name: widget.playerName, score: score, level: level),
    );
    // A failed save must not crash the game. The dialog still shows the error.
    result.ignore();
    return result;
  }

  void _onLeaveGame() {
    // Stop play during the exit animation so the saved score is final.
    isGameOver = true;
    _saveScore();
  }

  void showGameOverDialog() {
    final rankResult = _saveScore();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => PopScope(
        canPop: false,
        child: AlertDialog(
          backgroundColor: Color(0xFF1A1A1A),
          shape: RoundedRectangleBorder(side: BorderSide(color: Colors.redAccent), borderRadius: BorderRadius.circular(15)),
          title: Text("GAME OVER", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("LEVEL REACHED: $level\nTOTAL SCORE: $score", style: TextStyle(color: Colors.white, fontSize: 20)),
              FutureBuilder<int?>(
                future: rankResult,
                builder: (context, snapshot) {
                  if (!snapshot.hasError && snapshot.data == null) return SizedBox.shrink();
                  return Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: Text(
                      snapshot.hasError ? "Your score could not be saved." : "TOP 10 SCORE: #${snapshot.data}",
                      style: TextStyle(
                        color: snapshot.hasError ? Colors.redAccent : Colors.greenAccent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                Navigator.of(context).pop();
              },
              child: Text("MAIN MENU", style: TextStyle(color: Colors.white70)),
            ),
            TextButton(
              onPressed: () { Navigator.of(dialogContext).pop(); restartGame(); },
              child: Text("RETRY", style: TextStyle(color: Colors.yellow, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  void restartGame() {
    setState(() {
      score = 0; lives = 3; level = 1;
      isGameOver = false; isPaused = false; isLevelComplete = false;
      _scoreSaved = false;
      _resetBoard();
    });
    _startEnemyTimer();
  }

  void joystickMove(double x, double y) {
    if (isPaused) return;
    if (x.abs() > y.abs()) {
      if (x > 0.4) movePlayer(0, 1); else if (x < -0.4) movePlayer(0, -1);
    } else {
      if (y > 0.4) movePlayer(1, 0); else if (y < -0.4) movePlayer(-1, 0);
    }
  }

  Widget buildCell(int row, int col, int value) {
    bool isPacmanVisible = !_isInvulnerable || DateTime.now().millisecond % 400 < 200;
    if (row == playerRow && col == playerCol && isPacmanVisible) {
      return Container(
        color: Colors.black,
        foregroundDecoration: isPowered
            ? BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.greenAccent, width: 2),
              )
            : null,
        child: Center(
          child: CustomPaint(
            painter: PacmanPainter(direction: _getPacmanDirection(), mouthAngle: _mouthAngle),
            size: Size(22, 22),
          ),
        ),
      );
    }
    // Draw active enemies first so an offline one can never hide a threat.
    int enemy = -1;
    for (int i = 0; i < ghostPositions.length; i++) {
      if (ghostPositions[i].dy.toInt() != row || ghostPositions[i].dx.toInt() != col) continue;
      if (enemy == -1 || enemyOfflineTime[i] == 0) enemy = i;
      if (enemyOfflineTime[i] == 0) break;
    }
    if (enemy != -1) {
      final isOffline = enemyOfflineTime[enemy] > 0;
      // The target marker blinks during the last two seconds of power mode.
      final showTarget = isPowered && !isOffline && (powerRemaining > 2000 || powerRemaining % 400 < 200);
      return Container(
        color: Colors.black,
        foregroundDecoration: showTarget
            ? BoxDecoration(border: Border.all(color: Colors.amberAccent, width: 1.5))
            : null,
        child: Center(
          child: Opacity(
            opacity: isOffline ? 0.25 : 1,
            child: CustomPaint(
              painter: GhostPainter(
                color: [Colors.redAccent, Colors.pinkAccent, Colors.cyanAccent][enemy],
                direction: ghostDirections[enemy],
              ),
              size: Size(22, 22),
            ),
          ),
        ),
      );
    }
    switch (value) {
      case 1:
        return Container(
          margin: EdgeInsets.all(0.5),
          decoration: BoxDecoration(
            color: Color(0xFF000814),
            border: Border.all(color: Colors.blueAccent.withOpacity(0.4), width: 1),
            borderRadius: BorderRadius.circular(2),
            boxShadow: [BoxShadow(color: Colors.blue.withOpacity(0.1), blurRadius: 2)],
          ),
        );
      case 2:
        return Center(
          child: Container(
            width: 4, height: 4,
            decoration: BoxDecoration(
              color: Colors.yellow.withOpacity(0.8),
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Colors.yellow.withOpacity(0.5), blurRadius: 4)],
            ),
          ),
        );
      case 3:
        return Center(
          child: TweenAnimationBuilder(
            tween: Tween<double>(begin: 0.8, end: 1.2),
            duration: Duration(milliseconds: 500),
            builder: (context, double val, child) {
              return Transform.scale(
                scale: val,
                child: Container(
                  width: 10, height: 10,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: Colors.white.withOpacity(0.8), blurRadius: 10)],
                  ),
                ),
              );
            },
          ),
        );
      default:
        return Container(color: Colors.black);
    }
  }

  Offset _getPacmanDirection() {
    if (playerCol > prevCol) return Offset(1, 0);
    if (playerCol < prevCol) return Offset(-1, 0);
    if (playerRow > prevRow) return Offset(0, 1);
    return Offset(0, -1);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _onLeaveGame();
      },
      child: _buildGame(),
    );
  }

  Widget _buildGame() {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    border: Border.all(color: Colors.white.withOpacity(0.1)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("PLAYER", style: TextStyle(color: Colors.grey, fontSize: 10)),
                            Text(
                              widget.playerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: Colors.yellow, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 12),
                      Column(
                        children: [
                          Text("LEVEL", style: TextStyle(color: Colors.grey, fontSize: 10)),
                          Text("$level", style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      SizedBox(width: 16),
                      Column(
                        children: [
                          Text("SCORE", style: TextStyle(color: Colors.grey, fontSize: 10)),
                          Text("$score", style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      SizedBox(width: 16),
                      Row(
                        children: List.generate(3, (index) => Icon(
                          Icons.favorite,
                          color: index < lives ? Colors.redAccent : Colors.white10,
                          size: 20,
                        )),
                      )
                    ],
                  ),
                ),
              ),
            ),
            // Always takes up space so the maze does not move when power starts.
            SizedBox(
              height: 22,
              child: isPowered
                  ? Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Text(
                            "POWER ${(powerRemaining / 1000).ceil()}s",
                            style: TextStyle(color: Colors.greenAccent, fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: LinearProgressIndicator(
                              value: powerRemaining / powerDuration(level),
                              color: Colors.greenAccent,
                              backgroundColor: Colors.white10,
                            ),
                          ),
                        ],
                      ),
                    )
                  : null,
            ),
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: colCount / rowCount,
                  child: Container(
                    padding: EdgeInsets.all(4),
                    child: GridView.builder(
                      physics: NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: colCount,
                      ),
                      itemCount: rowCount * colCount,
                      itemBuilder: (context, index) {
                        int r = index ~/ colCount;
                        int c = index % colCount;
                        return buildCell(r, c, mazeLayout[r][c]);
                      },
                    ),
                  ),
                ),
              ),
            ),
            Container(
              height: 180,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.blue.withOpacity(0.05)],
                ),
              ),
              child: Center(
                child: Joystick(
                  mode: JoystickMode.all,
                  // The intro animation crashes if the screen closes while it plays.
                  includeInitialAnimation: false,
                  listener: (details) => joystickMove(details.x, details.y),
                  base: Container(
                    width: 100, height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.05),
                      border: Border.all(color: Colors.blueAccent.withOpacity(0.3), width: 2),
                    ),
                  ),
                  stick: Container(
                    width: 50, height: 50,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.yellow,
                      boxShadow: [BoxShadow(color: Colors.yellow.withOpacity(0.3), blurRadius: 15)],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PacmanPainter extends CustomPainter {
  final Offset direction;
  final double mouthAngle;
  PacmanPainter({required this.direction, required this.mouthAngle});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.yellow..style = PaintingStyle.fill;
    double startAngle = 0;
    if (direction.dx == 1) startAngle = mouthAngle;
    else if (direction.dx == -1) startAngle = pi + mouthAngle;
    else if (direction.dy == 1) startAngle = pi / 2 + mouthAngle;
    else if (direction.dy == -1) startAngle = 3 * pi / 2 + mouthAngle;

    canvas.drawArc(Rect.fromLTWH(0, 0, size.width, size.height), startAngle, 2 * pi - 2 * mouthAngle, true, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class GhostPainter extends CustomPainter {
  final Color color;
  final Offset direction;
  GhostPainter({required this.color, required this.direction});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color..maskFilter = MaskFilter.blur(BlurStyle.solid, 1.5);
    var path = Path();
    path.moveTo(0, size.height);
    path.lineTo(0, size.height * 0.4);
    path.arcToPoint(Offset(size.width, size.height * 0.4), radius: Radius.circular(size.width / 2), clockwise: true);
    path.lineTo(size.width, size.height);
    for (int i = 0; i <= 3; i++) {
      path.relativeLineTo(-size.width / 4, i % 2 == 0 ? -4 : 4);
    }
    canvas.drawPath(path, paint);
    final eyePaint = Paint()..color = Colors.white;
    canvas.drawCircle(Offset(size.width * 0.3, size.height * 0.4), 3, eyePaint);
    canvas.drawCircle(Offset(size.width * 0.7, size.height * 0.4), 3, eyePaint);
    final pupilPaint = Paint()..color = Colors.black;
    canvas.drawCircle(Offset(size.width * 0.3 + direction.dx * 1.5, size.height * 0.4 + direction.dy * 1.5), 1.5, pupilPaint);
    canvas.drawCircle(Offset(size.width * 0.7 + direction.dx * 1.5, size.height * 0.4 + direction.dy * 1.5), 1.5, pupilPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}