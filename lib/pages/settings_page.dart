import 'package:chinese_vocab_scroller/data/settings.dart';
import 'package:chinese_vocab_scroller/theme.dart';
import 'package:chinese_vocab_scroller/data/connector_manager.dart';
import 'package:chinese_vocab_scroller/vocabs/sqlite3_connector.dart';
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
        child: SingleChildScrollView(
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
              ConnectorSettings(),
            ],
          ),
        ),
      ),
    );
  }
}

class ConnectorSettings extends ConsumerWidget {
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
        return _VocabConnectorSettingWidget(
          connector,
          onDifficultyChange: (difficulty) => ref
              .read(connectorManagerProvider.notifier)
              .setDifficulty(connector.path, difficulty),
          onSelect: () => ref
              .read(connectorManagerProvider.notifier)
              .setCurrentCourse(connector.path),
          isCurrentCourse:
              ref.watch(connectorManagerProvider).currentCourse ==
              connector.path,
          onSyncGoalChange: (syncGoal) => ref
              .read(connectorManagerProvider.notifier)
              .setSyncGoal(connector.path, syncGoal),
        );
      }).toList(),
    );
  }
}

class _VocabConnectorSettingWidget extends StatelessWidget {
  const new(
    this.settings, {
    required this.isCurrentCourse,
    required this.onSelect,
    required this.onSyncGoalChange,
    required this.onDifficultyChange,
  });

  final VocabConnectorSettings settings;

  final bool isCurrentCourse;
  final VoidCallback onSelect;
  final void Function(SyncGoal goal) onSyncGoalChange;
  final void Function(Set<int> difficulty) onDifficultyChange;

  Sqlite3Connector? get _sqliteConnector {
    if (!isDbSynced) {
      return null;
    }
    return Sqlite3Connector(settings.connector.dbFilePath);
  }

  bool get isSyncEnabled =>
      settings.syncGoal == SyncGoal.syncDb ||
      settings.syncGoal == SyncGoal.syncAll;

  bool get isDbSynced => settings.syncState.syncedDb;

  bool get hasMultipleDifficulties => availableDifficulties.length > 1;

  Set<int> get selectedDifficulties => settings.difficulty;
  Set<int> get availableDifficulties =>
      _sqliteConnector?.getAvailableDifficulties() ?? {};

  @override
  Widget build(BuildContext context) {
    return FCard(
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  settings.courseName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Spacer(),
                FRadio(value: isCurrentCourse, onChange: (value) => onSelect()),
              ],
            ),
            SizedBox(height: 8),
            FTabs(
              control: .managed(
                initial: switch (settings.syncGoal) {
                  SyncGoal.syncNothing => 0,
                  SyncGoal.syncDb => 1,
                  SyncGoal.syncAll => 2,
                },
              ),
              onPress: (int index) {
                print(
                  'Selected tab index: $index for connector: ${settings.path}',
                );
                final syncGoal = switch (index) {
                  0 => SyncGoal.syncNothing,
                  1 => SyncGoal.syncDb,
                  2 => SyncGoal.syncAll,
                  _ => SyncGoal.syncNothing,
                };
                onSyncGoalChange(syncGoal);
              },
              children: [
                FTabEntry(label: Text('No Sync'), child: SizedBox.shrink()),
                FTabEntry(label: Text('DB Sync'), child: SizedBox.shrink()),
                FTabEntry(label: Text('Audio Sync'), child: SizedBox.shrink()),
              ],
            ),
            if (settings.syncState.isSyncing)
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0, left: 16.0),
                child: Row(
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 8),
                    Text('Syncing...'),
                  ],
                ),
              ),
            if (isSyncEnabled && hasMultipleDifficulties)
              FSelectMenuTile(
                title: Text("HSK-Level"),
                details: Text(
                  selectedDifficulties.isEmpty
                      ? "None"
                      : selectedDifficulties
                            .map((e) => e.toString())
                            .join(', '),
                ),
                autoHide: false,
                selectControl: FMultiValueControl.managed(
                  initial: selectedDifficulties,
                  onChange: (newValues) {
                    onDifficultyChange(newValues);
                  },
                ),
                menu: [
                  for (var value in availableDifficulties)
                    FSelectTile(
                      title: Text("HSK: ${value.toString()}"),
                      value: value,
                    ),
                ],
              ),
          ],
        ),
      ),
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
      if (settings.autoPlayAudio) 'autoPlayAudio',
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
          ref
              .read(settingsProvider.notifier)
              .updateAutoPlayAudio(newValues.contains('autoPlayAudio'));
        },
      ),
      children: [
        .tile(title: const Text('Show Pinyin'), value: 'showPinyin'),
        .tile(title: const Text('Hide Translation'), value: 'hideTranslation'),
        .tile(title: const Text('Auto Play Audio'), value: 'autoPlayAudio'),
      ],
    );
  }
}
