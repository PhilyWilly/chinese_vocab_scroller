import 'package:chinese_vocab_scroller/vocab_tile.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

class Sqlite3Connector {
  final String dbPath;

  Future<String> _dbPath() async {
    final dir = await getApplicationDocumentsDirectory();
    return '${dir.path}/$dbPath';
  }

  Sqlite3Connector(this.dbPath) {
    print('Sqlite3Connector initialized with dbPath: $dbPath');
  }

  Future<Database> openDatabase() async {
    final path = await _dbPath();
    return sqlite3.open(path);
  }

  Future<String> getAudioPath(int id) async {
    final db = await openDatabase();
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

  Future<List<int>> getDifficultyIds(Set<int> difficulties) async {
    final db = await openDatabase();
    final placeholders = List.filled(difficulties.length, '?').join(',');
    final result = db.select(
      'SELECT id FROM SENTENCE WHERE difficulty IN ($placeholders)',
      difficulties.toList(),
    );
    db.close();
    return result.map((row) => row['id'] as int).toList();
  }

  Future<VocabSentenceData> getSentenceData(int id) async {
    final db = await openDatabase();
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

  Future<Set<int>> getAvailableDifficulties() async {
    final db = await openDatabase();
    final result = db.select('SELECT DISTINCT difficulty FROM SENTENCE');
    db.close();
    return result.map((row) => row['difficulty'] as int).toSet();
  }
}
