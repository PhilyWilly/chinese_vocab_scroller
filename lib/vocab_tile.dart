import 'package:chinese_vocab_scroller/data/map_data.dart';
import 'package:chinese_vocab_scroller/helper/spoiler.dart';
import 'package:chinese_vocab_scroller/sound/sound_manager.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

class VocabTileData {
  final String id;
  final int hskLevel; // 1-6 + 7-9, 0 for non-HSK
  final String topic; // e.g., "greetings", "food", etc.
  final String sentenceType; // e.g., "statement", "question", etc.
  final String chinese; // Simplified Chinese
  final String traditional; // Traditional Chinese
  final String pinyin; // Pinyin with tone marks
  final String pinyinNumbered; // Pinyin with numbers for tones
  final Map<String, String> translation; // e.g., {"en": "Hello", "es": "Hola"} app is on english. En is almost always present. Don't translate in other languages.
  final List<Map> tokens; // List of tokens, each token is a map with keys "word", "pinyin", "gloss_en". Each token of the sentence is present in order.
  final List grammarPoints; // List of grammar points. Can be empty. Example: ["您 (polite you)"]
  final List<String> grammarTags;
  final Map audio; // Map of audio files, e.g., {"normal": "path/to/audio_normal.mp3", "slow": "path/to/audio_slow.mp3"}
  final int examVocabLevel2025; // nullable vocabulary-only estimate under the 2025 exam syllabus; 7 means the combined 7–9 band, not an official sentence grade. Grammar and senses/POS are not assessed.
  final String? audioNormal; // Path to normal speed audio file
  final String? audioSlow; // Path to slow speed audio file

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
          return Padding(
            padding: const EdgeInsets.all(8.0)
                .add(const EdgeInsets.only(bottom: 128.0)),
            child: _VocabTileWidget(
              data: data,
              onPlayNormal: () => _playAudio(data.audioNormal),
              onPlaySlow: () => _playAudio(data.audioSlow),
            ),
          );
        }
        return const Placeholder();
      },
    );
  }
}

class _VocabTileWidget extends StatelessWidget {
  const _VocabTileWidget({
    required this.data,
    required this.onPlayNormal,
    required this.onPlaySlow,
  });

  final VocabTileData data;
  final VoidCallback onPlayNormal;
  final VoidCallback onPlaySlow;

  String _prettierText(String text) {
    return text
        .replaceAll(RegExp('-'), ' ')
        .replaceAll(RegExp('_'), ' ')
        .capitalizeSentence();
  }

  @override
  Widget build(BuildContext context) {
    return FCard(
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Stack(
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                Row(
                  spacing: 4.0,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Spacer(),

                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Text(
                        _prettierText(data.topic),
                        style: const TextStyle(fontSize: 18.0),
                      ),
                    ),
                    const Spacer(),
                  ],
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _ChineseSentenceWidget(data: data.tokens),
                        SizedBox(height: 32.0),
                        Spoiler(
                          child: Text(
                            data.translation['en'] ?? 'No Translation',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 24.0),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Positioned(
              top: 0,
              left: 0,
              child: FButton.icon(
                onPress: onPlayNormal,
                size: FButtonSizeVariant.sm,
                child: const Icon(FLucideIcons.volume2),
              ),
            ),
            Positioned(
              top: 0,
              right: 0,
              child: FBadge(
                variant: FBadgeVariant.secondary,
                child: Text('HSK: ${data.hskLevel}'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChineseSentenceWidget extends StatefulWidget {
  const _ChineseSentenceWidget({super.key, required this.data});

  final List<Map<dynamic, dynamic>> data;

  @override
  State<_ChineseSentenceWidget> createState() => _ChineseSentenceWidgetState();
}

class _ChineseSentenceWidgetState extends State<_ChineseSentenceWidget> {
  int? openedTokenIndex;
  final List<OverlayPortalController> _controllers = [];

  @override
  void initState() {
    super.initState();
    _controllers.addAll(
      List.generate(widget.data.length, (_) => OverlayPortalController()),
    );
  }

  // This can be set to the index of the token that should have its portal open.
  @override
  Widget build(BuildContext context) {
    return Wrap(
      children: [
        for (int i = 0; i < widget.data.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2.0),
            child: _ChineseWordWidget(
              token: widget.data[i],
              onTab: (OverlayPortalController controller) {
                setState(() {
                  _controllers[i] = controller; // In Germany we call this Pfusch. Please don't tell anyone!
                  if (openedTokenIndex != null && openedTokenIndex != i) {
                    _controllers[openedTokenIndex!].hide();
                  }
                  openedTokenIndex = openedTokenIndex == i ? null : i;
                  _controllers[i].toggle();
                });
              },
            ),
          ),
      ],
    );
  }
}

class _ChineseWordWidget extends StatelessWidget {
  const _ChineseWordWidget({
    super.key,
    required this.token,
    required this.onTab,
  });

  final Map<dynamic, dynamic> token;
  final Function(OverlayPortalController) onTab;

  @override
  Widget build(BuildContext context) {
    return FPortal(
      portalBuilder:
          (
            BuildContext context,
            OverlayPortalController controller,
            ValueListenable<({Rect child, Size portal})?> geometry,
          ) {
            return ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 300),
              child: FCard(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12.0,
                    vertical: 4.0,
                  ),
                  child: Text(token['gloss_en']),
                ),
              ),
            );
          },
      builder: (context, controller, child) => GestureDetector(
        onTap: () {
          onTab(controller);
        },
        child: child,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            style: TextStyle(
              fontSize: 20.0,
              fontWeight: FontWeight.w300,
              color: context.theme.colors.mutedForeground,
            ),
            token['pinyin'],
          ),
          Text(
            style: TextStyle(fontWeight: FontWeight.w500, fontSize: 42.0),
            token['word'],
          ),
        ],
      ),
    );
  }
}

extension on String {
  String capitalizeSentence() {
    if (isEmpty) return this;
    return this.split(' ').map((w) => w.capitalize()).join(' ');
  }

  String capitalize() {
    return length > 0 ? '${this[0].toUpperCase()}${substring(1)}' : this;
  }
}
