import 'package:chinese_vocab_scroller/application_documents_directory.dart';
import 'package:chinese_vocab_scroller/data/settings.dart';
import 'package:chinese_vocab_scroller/pages/debug_page.dart';
import 'package:chinese_vocab_scroller/pages/homescreen.dart';
import 'package:chinese_vocab_scroller/sound/sound_manager.dart';
import 'package:chinese_vocab_scroller/theme.dart';
import 'package:chinese_vocab_scroller/data/connector_manager.dart';
import 'package:chinese_vocab_scroller/vocabs/metadata_connector.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp;
import 'package:shared_preferences/shared_preferences.dart';

const bool debugMode = false; // Set to true to enable debug features

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  ApplicationDocumentsDirectory.ensureInitialized();
  await Hive.initFlutter();
  await SoundManager().init();
  final prefs = await SharedPreferences.getInstance();
  await MetadataConnector()
      .setup(); // Ensure MetadataConnector is set up before proceeding
  final container = ProviderContainer(
    overrides: [
      sharedSettingsProvider.overrideWithValue(prefs),
      sharedConnectorsProvider.overrideWithValue(prefs),
    ],
  );

  await container.read(connectorManagerProvider.notifier).setup();

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: MyApp(prefs: prefs),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.prefs});

  final SharedPreferences prefs;

  @override
  Widget build(BuildContext context) {
    final theme = getTheme(context);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      color: theme.colors.background,
      home: FTheme(
        data: theme,
        child: debugMode ? const DebugPage() : const Homescreen(),
      ),
    );
  }
}
