import 'dart:math';

import 'package:path/path.dart';
import 'package:vocab_scroller/data/settings.dart';
import 'package:vocab_scroller/helper/spoiler.dart';
import 'package:vocab_scroller/sound/sound_manager.dart';
import 'package:vocab_scroller/vocabs/metadata_connector.dart';
import 'package:vocab_scroller/vocabs/sqlite3_connector.dart';
import 'package:vocab_scroller/data/connector_manager.dart';
import 'package:dotted_line/dotted_line.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

const double linePadding = 4.0; // Padding between the two lines
const double lineSpacing = 10.0;
const double wordSpacing = 16.0;
const int dashLineAlpha = 200; // Alpha value for the dash line color

class VocabTile extends ConsumerWidget {
  const new({super.key, required this.id});

  final String id;

  VocabSentenceData? _data(WidgetRef ref) {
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
    final VocabSentenceData? data = _data(ref);
    final settings = ref.watch(settingsProvider);
    if (data == null) {
      return const Center(child: Text('No data available for this entry.'));
    }
    if (settings.autoPlayAudio) {
      _playAudio(data.audio); // Play audio when the widget is built
    }
    return Padding(
      padding: const EdgeInsets.all(8.0)
          .add(const EdgeInsets.only(bottom: 128.0)),
      child: _VocabTileWidget(
        data: data,
        onPlayNormal: () => _playAudio(data.audio),
      ),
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
    final currentConnector = ref
        .watch(connectorManagerProvider)
        .currentVocabConnector;
    final coursePath = currentConnector?.vocabPath ?? '';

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
                child: _DifficultyWidget(
                  path: coursePath,
                  difficulty: data.difficulty.toString(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DifficultyWidget extends StatelessWidget {
  const new({required this.path, required this.difficulty});

  final String path;
  final String difficulty;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: MetadataConnector().getCourseConfig(path),
      builder: (context, asyncSnapshot) {
        String difficultyName = 'Difficulty';
        if (asyncSnapshot.connectionState == ConnectionState.done &&
            asyncSnapshot.hasData) {
          final courseConfig = asyncSnapshot.data;
          if (courseConfig != null) {
            difficultyName = courseConfig.difficultyName;
          }
        }
        return Text('$difficultyName: $difficulty');
      },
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
      runSpacing: wordSpacing,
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

  double measureTextWidth(String text, TextStyle style, BuildContext context) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      maxLines: 1,
      textDirection: Directionality.of(context),
    )..layout();
    return painter.width;
  }

  double lineWidth(BuildContext context, SettingsData settings) {
    final latinStyle = TextStyle(
      fontSize: 20.0,
      fontWeight: FontWeight.w300,
      color: context.theme.colors.mutedForeground,
    );
    const wordStyle = TextStyle(fontWeight: FontWeight.w500, fontSize: 42.0);

    final showLatin =
        settings.showPinyin && token.latin != null && token.latin!.isNotEmpty;

    final lineWidth = max(
      showLatin ? measureTextWidth(token.latin!, latinStyle, context) : 0.0,
      measureTextWidth(token.word, wordStyle, context),
    );

    return lineWidth - linePadding;
  }

  Widget buildContent(
    BuildContext context,
    String word,
    String latin,
    bool showLatin,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showLatin && latin.isNotEmpty)
          Text(
            style: TextStyle(
              fontSize: 20.0,
              fontWeight: FontWeight.w300,
              color: context.theme.colors.mutedForeground,
              height: 1.0,
            ),
            token.latin!,
          ),
        Text(
          style: TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 42.0,
            height: 1.0,
          ),
          token.word,
        ),
      ],
    );
  }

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
        children: [
          buildContent(
            context,
            token.word,
            token.latin ?? '',
            settings.showPinyin,
          ),
          SizedBox(height: lineSpacing),
          DottedLine(
            dashColor: context.theme.colors.mutedForeground.withAlpha(
              dashLineAlpha,
            ),
            lineLength: lineWidth(
              context,
              settings,
            ) /* Here what the both texts from aboth are wide */,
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
