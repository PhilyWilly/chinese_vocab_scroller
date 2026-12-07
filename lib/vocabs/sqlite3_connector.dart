import 'dart:io';

import 'package:chinese_vocab_scroller/application_documents_directory.dart';
import 'package:chinese_vocab_scroller/vocab_tile.dart';
import 'package:sqlite3/sqlite3.dart';

class Sqlite3Connector {
  final String dbPath;

  String get _dbPath {
    final dir = ApplicationDocumentsDirectory.path;
    return '${dir.path}/$dbPath';
  }

  Sqlite3Connector(this.dbPath);

  bool get dbFileExists => File(_dbPath).existsSync();

  Database openDatabase() {
    final path = _dbPath;
    print('Opening SQLite database at: $path');
    if (!dbFileExists) {
      throw Exception('Database file does not exist at path: $path');
    }
    return sqlite3.open(path);
  }

  String getAudioPath(int id) {
    final db = openDatabase();
    final result = db.select('SELECT audio_file FROM SENTENCE WHERE id = ?', [
      id,
    ]);
    db.close();
    if (result.isNotEmpty) {
      return result.first['audio_file'] as String;
    } else {
      throw Exception('No audio path found for id $id');
    }
  }

  List<int> getDifficultyIds(Set<int> difficulties) {
    final db = openDatabase();
    final placeholders = List.filled(difficulties.length, '?').join(',');
    final result = db.select(
      'SELECT id FROM SENTENCE WHERE difficulty IN ($placeholders)',
      difficulties.toList(),
    );
    db.close();
    return result.map((row) => row['id'] as int).toList();
  }

  VocabSentenceData getSentenceData(int id) {
    final db = openDatabase();
    final result = db.select(
      'SELECT id, difficulty, topic, sentence, latin, translation, audio_file FROM SENTENCE WHERE id = ?',
      [id],
    );
    if (result.isEmpty) {
      db.close();
      throw Exception('No sentence found for id $id');
    }
    final row = result.first;
    final tokensResult = db.select(
      'SELECT word, latin, translation FROM WORD WHERE sentence_id = ? ORDER BY word_index ASC',
      [id],
    );
    db.close();
    final tokens = tokensResult
        .map(
          (tokenRow) => VocabWordData(
            word: tokenRow['word'] as String,
            latin: tokenRow['latin'] as String?,
            translation: tokenRow['translation'] as String,
          ),
        )
        .toList();
    return VocabSentenceData(
      id: row['id'] as int,
      difficulty: row['difficulty'] as int,
      topic: row['topic'] as String,
      sentence: row['sentence'] as String,
      latin: row['latin'] as String?,
      translation: row['translation'] as String,
      tokens: tokens,
      audio: row['audio_file'] as String,
    );
  }

  Set<int> getAvailableDifficulties() {
    final db = openDatabase();
    final result = db.select('SELECT DISTINCT difficulty FROM SENTENCE');
    db.close();
    return result.map((row) => row['difficulty'] as int).toSet();
  }
}
