import 'package:chinese_vocab_scroller/data/settings.dart';
import 'package:chinese_vocab_scroller/helper/spoiler.dart';
import 'package:chinese_vocab_scroller/sound/sound_manager.dart';
import 'package:chinese_vocab_scroller/vocabs/sqlite3_connector.dart';
import 'package:chinese_vocab_scroller/data/connector_manager.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

class VocabWordData {
  final String word;
  final String? latin;
  final String translation;

  const VocabWordData({
    required this.word,
    required this.latin,
    required this.translation,
  });
}

class VocabSentenceData {
  final int id;
  final int difficulty; // 1-6 + 7-9, 0 for non-HSK
  final String topic; // e.g., "greetings", "food", etc.
  final String sentence; // Simplified Chinese
  final String? latin; // Pinyin with tone marks
  final String translation; // e.g., {"en": "Hello", "es": "Hola"} app is on english. En is almost always present. Don't translate in other languages.
  final List<VocabWordData> tokens; // List of tokens, each token is a map with keys "word", "pinyin", "gloss_en". Each token of the sentence is present in order.
  final String audio; // Map of audio files, e.g., {"normal": "path/to/audio_normal.mp3", "slow": "path/to/audio_slow.mp3"}

  VocabSentenceData({
    required this.id,
    required this.difficulty,
    required this.topic,
    required this.sentence,
    required this.latin,
    required this.translation,
    required this.tokens,
    required this.audio,
  });
}

class VocabTile extends ConsumerWidget {
  const new({super.key, required this.id});

  final String id;

  Future<VocabSentenceData?> _dataFuture(WidgetRef ref) async {
    final currentConnector = ref
        .watch(connectorManagerProvider)
        .currentVocabConnector;
    final sqliteConnector = Sqlite3Connector(currentConnector!.dbFilePath);
    return sqliteConnector.getSentenceData(int.parse(id));
  }

  void _playAudio(String? audioUrl) {
    if (audioUrl == null || audioUrl.isEmpty) {
      print('No audio available for this entry.');
      return;
    }
    SoundManager().playSound(audioUrl);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder(
      future: _dataFuture(ref),
      builder: (context, asyncSnapshot) {
        if (asyncSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: FCircularProgress());
        } else if (asyncSnapshot.hasError) {
          return Center(child: Text('Error: ${asyncSnapshot.error}'));
        } else if (asyncSnapshot.hasData) {
          final VocabSentenceData data = asyncSnapshot.data!;
          print('Dataset for id $id: ${data.difficulty}');
          _playAudio(data.audio);
          return Padding(
            padding: const EdgeInsets.all(8.0)
                .add(const EdgeInsets.only(bottom: 128.0)),
            child: _VocabTileWidget(
              data: data,
              onPlayNormal: () => _playAudio(data.audio),
            ),
          );
        }
        return const Placeholder();
      },
    );
  }
}

class _VocabTileWidget extends ConsumerWidget {
  const _VocabTileWidget({required this.data, required this.onPlayNormal});

  final VocabSentenceData data;
  final VoidCallback onPlayNormal;

  String _prettierText(String text) {
    return text
        .replaceAll(RegExp('-'), ' ')
        .replaceAll(RegExp('_'), ' ')
        .capitalizeSentence();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);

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
                        if (settings.hideTranslation)
                          Spoiler(
                            child: Text(
                              data.translation,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 24.0),
                            ),
                          )
                        else
                          Text(
                            data.translation,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 24.0),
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
                child: Text('HSK: ${data.difficulty}'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChineseSentenceWidget extends StatefulWidget {
  const _ChineseSentenceWidget({required this.data});

  final List<VocabWordData> data;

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

class _ChineseWordWidget extends ConsumerWidget {
  const _ChineseWordWidget({required this.token, required this.onTab});

  final VocabWordData token;
  final Function(OverlayPortalController) onTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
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
                  child: Text(token.translation),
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
          if (settings.showPinyin &&
              token.latin != null &&
              token.latin!.isNotEmpty)
            Text(
              style: TextStyle(
                fontSize: 20.0,
                fontWeight: FontWeight.w300,
                color: context.theme.colors.mutedForeground,
              ),
              token.latin!,
            ),
          Text(
            style: TextStyle(fontWeight: FontWeight.w500, fontSize: 42.0),
            token.word,
          ),
        ],
      ),
    );
  }
}

extension on String {
  String capitalizeSentence() {
    if (isEmpty) return this;
    return split(' ').map((w) => w.capitalize()).join(' ');
  }

  String capitalize() {
    return length > 0 ? '${this[0].toUpperCase()}${substring(1)}' : this;
  }
}
