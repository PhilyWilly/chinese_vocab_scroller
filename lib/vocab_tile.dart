import 'package:chinese_vocab_scroller/data/map_data.dart';
import 'package:chinese_vocab_scroller/sound/sound_manager.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

class VocabTileData {
  final String id;
  final int hskLevel;
  final String topic;
  final String sentenceType;
  final String chinese;
  final String traditional;
  final String pinyin;
  final String pinyinNumbered;
  final Map<String, String> translation;
  final List<Map> tokens;
  final List grammarPoints;
  final List<String> grammarTags;
  final Map audio;
  final int examVocabLevel2025;
  final String? audioNormal;
  final String? audioSlow;

  VocabTileData({
    required this.id,
    required this.hskLevel,
    required this.topic,
    required this.sentenceType,
    required this.chinese,
    required this.traditional,
    required this.pinyin,
    required this.pinyinNumbered,
    required this.translation,
    required this.tokens,
    required this.grammarPoints,
    required this.grammarTags,
    required this.audio,
    required this.examVocabLevel2025,
    required this.audioNormal,
    required this.audioSlow,
  });

  static Future<VocabTileData?> fromIdMap(String id) async {
    final map = MapData.idMap[id] ??= {};
    if (map.isEmpty) {
      print('No data found for id: $id');
      return null;
    }
    return VocabTileData(
      id: map['id'] as String,
      hskLevel: map['hsk_level'] as int,
      topic: map['topic'] as String,
      sentenceType: map['sentence_type'] as String,
      chinese: map['chinese'] as String,
      traditional: map['traditional'] as String,
      pinyin: map['pinyin'] as String,
      pinyinNumbered: map['pinyin_numbered'] as String,
      translation: Map<String, String>.from(map['translation'] as Map),
      tokens: List<Map>.from(map['tokens'] as List),
      grammarPoints: List.from(map['grammar_points'] as List),
      grammarTags: List<String>.from(map['grammar_tags'] as List),
      audio: Map.from(map['audio'] as Map),
      examVocabLevel2025: map['exam_vocab_level_2025'] as int,
      audioNormal: map['audio_normal'] as String?,
      audioSlow: map['audio_slow'] as String?,
    );
  }
}

class VocabTile extends StatelessWidget {
  const new({super.key, required this.id});

  final String id;

  Future<VocabTileData?> get _dataFuture async {
    final start = DateTime.now();
    final result = await VocabTileData.fromIdMap(id);
    print(
      'Fetching data for id $id took ${DateTime.now().difference(start).inMilliseconds} ms',
    );
    return result;
  }

  void _playAudio(String? audioUrl) {
    if (audioUrl == null || audioUrl.isEmpty) {
      print('No audio available for this entry.');
      return;
    }
    SoundManager().playSound(audioUrl);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _dataFuture,
      builder: (context, asyncSnapshot) {
        if (asyncSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: FCircularProgress());
        } else if (asyncSnapshot.hasError) {
          return Center(child: Text('Error: ${asyncSnapshot.error}'));
        } else if (asyncSnapshot.hasData) {
          final VocabTileData data = asyncSnapshot.data!;
          print('Dataset for id $id: ${data.hskLevel}');
          _playAudio(data.audioNormal);
          return Center(
            child: Text(
              '${data.chinese} (${data.pinyin}) - ${data.translation['en']} [HSK Level: ${data.hskLevel}]',
            ),
          );
        }
        return const Placeholder();
      },
    );
  }
}
