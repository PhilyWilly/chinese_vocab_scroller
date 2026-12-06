import 'package:chinese_vocab_scroller/data/settings.dart';
import 'package:chinese_vocab_scroller/data/connector_manager.dart';
import 'package:chinese_vocab_scroller/vocabs/cloudflare_connector.dart';
import 'package:chinese_vocab_scroller/vocabs/vocab_connector.dart';
import 'package:chinese_vocab_scroller/pages/settings_page.dart';
import 'package:chinese_vocab_scroller/theme.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

class DebugPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return FTheme(
      data: getTheme(context),
      child: FScaffold(
        header: FHeader(
          title: const Text(
            'Debug Page',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          suffixes: [
            FButton.icon(
              onPress: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const SettingsPage()),
                );
              },
              child: const Icon(FLucideIcons.settings),
            ),
          ],
        ),
        childPad: false,
        child: Column(children: [Expanded(child: _DebugContent())]),
      ),
    );
  }
}

class _DebugContent extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      spacing: 8.0,
      children: [
        FButton(
          onPress: () async {
            final conn = VocabConnector("chinese/no7z");
            await conn.setup();
          },
          child: const Text('Test VocabConnector'),
        ),
        FButton(
          onPress: () async {
            final settings = ref.read(settingsProvider);
            final connectors = ref.read(connectorManagerProvider);
            print('Current Settings:');
            print('Show Pinyin: ${settings.showPinyin}');
            print('Hide Translation: ${settings.hideTranslation}');
            print(
              'Vocab Connector Settings: ${connectors.currentCourse ?? 'None'}',
            );
          },
          child: const Text('Read Settings'),
        ),
      ],
    );
  }
}
