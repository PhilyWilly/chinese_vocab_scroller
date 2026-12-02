import 'package:chinese_vocab_scroller/data/settings.dart';
import 'package:chinese_vocab_scroller/theme.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const Set<int> allHSKLevels = {0, 1, 2, 3, 4, 5, 6};

class SettingsPage extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final Set<int> hskLevels = settings.hskLevel;
    print('Current HSK Levels: $hskLevels');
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
            FSelectMenuTile(
              title: Text("HSK-Level"),
              autoHide: false,
              selectControl: .managed(
                initial: hskLevels,
                onChange: (newValue) {
                  ref.read(settingsProvider.notifier).updateHSKSet(newValue);
                  print('Saved HSK Levels: $newValue');
                },
              ),
              menu: allHSKLevels.map((level) {
                return FSelectTile<int>(
                  value: level,
                  title: Text(level == 0 ? 'Other' : 'HSK $level'),
                );
              }).toList(),
            ),
            FSelectTileGroup(
              children: [
                .tile(title: const Text('Theme'), value: 'theme'),
                .tile(title: const Text('Theme'), value: 'theme'),
                .tile(title: const Text('Theme'), value: 'theme'),
                .tile(title: const Text('Theme'), value: 'theme'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
