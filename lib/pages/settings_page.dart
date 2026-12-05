import 'package:chinese_vocab_scroller/data/settings.dart';
import 'package:chinese_vocab_scroller/theme.dart';
import 'package:chinese_vocab_scroller/vocabs/sqlite3_connector.dart';
import 'package:chinese_vocab_scroller/vocabs/vocab_connector_manager.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SettingsPage extends ConsumerWidget {
  const new({super.key});

  Future<Set<int>> _allDifficulties() async {
    final connector = VocabConnectorManager().currentVocabConnector;
    if (connector == null) {
      return {};
    }
    return await Sqlite3Connector(connector.dbFilePath)
        .getAvailableDifficulties();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.read(settingsProvider);
    final Set<int> hskLevels = settings.difficulties;
    final Set<String> selectedOptions = {
      if (settings.showPinyin) 'showPinyin',
      if (settings.hideTranslation) 'hideTranslation',
    };
    return FTheme(
      data: getTheme(context),
      child: FScaffold(
        // childPad: false,
        header: FHeader(
          title: const Text(
            'Settings',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          suffixes: [
            FButton.icon(
              onPress: () {
                Navigator.of(context).pop();
              },
              child: const Icon(FLucideIcons.x),
            ),
          ],
        ),
        child: Column(
          spacing: 8.0,
          children: [
            FutureBuilder(
              future: _allDifficulties(),
              builder: (context, asyncSnapshot) {
                if (asyncSnapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: FCircularProgress());
                }
                if (asyncSnapshot.hasError) {
                  return Center(child: Text('Error: ${asyncSnapshot.error}'));
                }
                if (!asyncSnapshot.hasData || asyncSnapshot.data!.isEmpty) {
                  return const Center(
                    child: Text('No difficulties available.'),
                  );
                }
                return FSelectMenuTile(
                  title: Text("HSK-Level"),
                  autoHide: false,
                  selectControl: .managed(
                    initial: hskLevels,
                    onChange: (newValue) {
                      ref
                          .read(settingsProvider.notifier)
                          .updateHSKSet(newValue);
                    },
                  ),
                  menu: asyncSnapshot.data!.map((level) {
                    return FSelectTile<int>(
                      value: level,
                      title: Text('HSK $level'),
                    );
                  }).toList(),
                );
              },
            ),
            FSelectTileGroup<String>(
              control: .managed(
                initial: selectedOptions,
                onChange: (newValues) {
                  ref
                      .read(settingsProvider.notifier)
                      .updateShowPinyin(newValues.contains('showPinyin'));
                  ref
                      .read(settingsProvider.notifier)
                      .updateHideTranslation(
                        newValues.contains('hideTranslation'),
                      );
                },
              ),
              children: [
                .tile(title: const Text('Show Pinyin'), value: 'showPinyin'),
                .tile(
                  title: const Text('Hide Translation'),
                  value: 'hideTranslation',
                ),
              ],
            ),
            FCard(
              child: FItemGroup(
                children: [
                  FItem(
                    prefix: const Icon(FLucideIcons.user),
                    title: const Text('Personalization'),
                    suffix: const Icon(FLucideIcons.chevronRight),
                    onPress: () {},
                  ),
                  FItem(
                    prefix: const Icon(FLucideIcons.wifi),
                    title: const Text('WiFi'),
                    details: const Text('Duobase (5G)'),
                    suffix: const Icon(FLucideIcons.chevronRight),
                    onPress: () {},
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
