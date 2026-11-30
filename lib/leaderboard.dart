import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ScoreEntry {
  final String name;
  final int score;
  final int level;

  const ScoreEntry({required this.name, required this.score, required this.level});

  String encode() => jsonEncode({'name': name, 'score': score, 'level': level});

  /// Returns null if the saved text is damaged, so one bad entry cannot
  /// make the rest of the leaderboard unreadable.
  static ScoreEntry? tryDecode(String text) {
    try {
      final data = jsonDecode(text);
      if (data case {'name': String name, 'score': int score, 'level': int level}) {
        return ScoreEntry(name: name, score: score, level: level);
      }
    } on FormatException {
      // Handled below.
    }
    return null;
  }
}

/// The best scores saved on this device, highest first.
class Leaderboard {
  static const int maxEntries = 10;
  static const String storageKey = 'leaderboard';

  static Future<List<ScoreEntry>> load() async {
    return _read(await SharedPreferences.getInstance());
  }

  /// Saves [entry] if it makes the top 10. Returns its rank, starting at 1,
  /// or null if it did not make the list. Earlier scores win ties.
  static Future<int?> add(ScoreEntry entry) async {
    if (entry.score <= 0) return null;
    final prefs = await SharedPreferences.getInstance();

    // Nothing is awaited between reading and updating the list, so two saves
    // cannot overwrite each other.
    final entries = _read(prefs);
    final position = entries.where((other) => other.score >= entry.score).length;
    if (position >= maxEntries) return null;
    entries.insert(position, entry);
    final saved = await prefs.setStringList(
      storageKey,
      entries.take(maxEntries).map((e) => e.encode()).toList(),
    );
    if (!saved) throw StateError('The score could not be saved.');
    return position + 1;
  }

  static List<ScoreEntry> _read(SharedPreferences prefs) {
    final saved = prefs.getStringList(storageKey) ?? [];
    return saved.map(ScoreEntry.tryDecode).nonNulls.toList();
  }
}

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  final Future<List<ScoreEntry>> _entries = Leaderboard.load();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.black,
        centerTitle: true,
        title: const Text(
          'TOP 10',
          style: TextStyle(color: Colors.yellow, fontWeight: FontWeight.bold, letterSpacing: 4),
        ),
      ),
      body: SafeArea(
        child: FutureBuilder<List<ScoreEntry>>(
          future: _entries,
          builder: (context, snapshot) {
            if (snapshot.hasError) return _message('Scores could not be loaded.');
            final entries = snapshot.data;
            if (entries == null) return const Center(child: CircularProgressIndicator());
            if (entries.isEmpty) return _message('No scores yet. Play a game to set the first one!');
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: entries.length,
              itemBuilder: (context, index) => _row(index + 1, entries[index]),
            );
          },
        ),
      ),
    );
  }

  Widget _message(String text) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white70, fontSize: 16),
        ),
      ),
    );
  }

  Widget _row(int rank, ScoreEntry entry) {
    final color = rank == 1 ? Colors.yellow : Colors.white;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: rank == 1 ? Colors.yellow : Colors.white10),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 40,
            child: Text('#$rank', style: TextStyle(color: color, fontWeight: FontWeight.bold)),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: color, fontWeight: FontWeight.bold),
                ),
                Text('LEVEL ${entry.level}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '${entry.score}',
            style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
