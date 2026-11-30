import 'package:chinese_vocab_scroller/vocab_scroller.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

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
          FButton(
            onPress: () {
              // Implement your settings action here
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
