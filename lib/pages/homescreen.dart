import 'package:chinese_vocab_scroller/pages/settings_page.dart';
import 'package:chinese_vocab_scroller/vocab_scroller.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

class Homescreen extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return FScaffold(
      header: FHeader(
        title: const Text(
          'Chinese Vocab Scroller',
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
      child: Column(children: [Expanded(child: VocabScroller())]),
    );
  }
}
