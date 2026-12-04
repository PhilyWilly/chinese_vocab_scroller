import 'package:chinese_vocab_scroller/pages/debug_page.dart';
import 'package:chinese_vocab_scroller/pages/homescreen.dart';
import 'package:chinese_vocab_scroller/sound/sound_manager.dart';
import 'package:chinese_vocab_scroller/theme.dart';
import 'package:chinese_vocab_scroller/vocabs/vocab_connector_manager.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp;

const bool debugMode = false; // Set to true to enable debug features

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SoundManager().init();
  await Hive.initFlutter();
  // Hive.registerAdapter(NoteAdapter());
  await VocabConnectorManager().setup();
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = getTheme(context);
    return ProviderScope(
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        color: theme.colors.background,
        home: FTheme(
          data: theme,
          child: debugMode ? const DebugPage() : const Homescreen(),
        ),
      ),
    );
  }
}
