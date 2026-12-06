import 'package:chinese_vocab_scroller/data/settings.dart';
import 'package:chinese_vocab_scroller/theme.dart';
import 'package:chinese_vocab_scroller/vocabs/local_storage_connector.dart';
import 'package:chinese_vocab_scroller/vocabs/sqlite3_connector.dart';
import 'package:chinese_vocab_scroller/data/connector_manager.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class SettingsPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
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
            AppearanceSettings(),
            Text(
              'Vocab Connectors',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: context.theme.colors.primaryForeground,
              ),
            ),
            VocabConnectorSettings(),
          ],
        ),
      ),
    );
  }
}

class VocabConnectorSettings extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connectors = ref.watch(connectorManagerProvider);
    final connectorSettings = connectors.vocabConnectorSettings;
    if (connectorSettings.isEmpty) {
      return const Center(child: Text('No vocab connectors available.'));
    }
    return Column(
      spacing: 8.0,
      children: connectorSettings.map((connector) {
        return FCard(
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      connector.courseName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Spacer(),
                    FRadio(
                      value:
                          ref.watch(connectorManagerProvider).currentCourse ==
                          connector.path,
                      onChange: (value) {
                        ref
                            .read(connectorManagerProvider.notifier)
                            .setCurrentCourse(connector.path);
                      },
                    ),
                  ],
                ),
                SizedBox(height: 8),
                FTabs(
                  control: .managed(
                    initial: switch (ref
                        .watch(connectorManagerProvider)
                        .currentVocabConnectorSettings
                        ?.syncState) {
                      SyncState.syncNothing => 0,
                      SyncState.syncDb => 1,
                      SyncState.syncAll => 2,
                      _ => 0,
                    },
                  ),
                  onPress: (int index) {
                    print(
                      'Selected tab index: $index for connector: ${connector.path}',
                    );
                    final syncState = switch (index) {
                      0 => SyncState.syncNothing,
                      1 => SyncState.syncDb,
                      2 => SyncState.syncAll,
                      _ => SyncState.syncNothing,
                    };
                    ref
                        .read(connectorManagerProvider.notifier)
                        .setSyncState(connector.path, syncState);
                  },
                  children: [
                    FTabEntry(label: Text('No Sync'), child: SizedBox.shrink()),
                    FTabEntry(label: Text('DB Sync'), child: SizedBox.shrink()),
                    FTabEntry(
                      label: Text('Audio Sync'),
                      child: SizedBox.shrink(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class AppearanceSettings extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final Set<String> selectedOptions = {
      if (settings.showPinyin) 'showPinyin',
      if (settings.hideTranslation) 'hideTranslation',
    };
    return FSelectTileGroup<String>(
      control: .managed(
        initial: selectedOptions,
        onChange: (newValues) {
          ref
              .read(settingsProvider.notifier)
              .updateShowPinyin(newValues.contains('showPinyin'));
          ref
              .read(settingsProvider.notifier)
              .updateHideTranslation(newValues.contains('hideTranslation'));
        },
      ),
      children: [
        .tile(title: const Text('Show Pinyin'), value: 'showPinyin'),
        .tile(title: const Text('Hide Translation'), value: 'hideTranslation'),
      ],
    );
  }
}
