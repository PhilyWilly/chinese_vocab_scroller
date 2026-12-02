/// Chinese Vocab Scoller
///
/// @description     This is a TikTok like scroller to learn Chinese
/// @author          David Wesch <info@davidwesch.de>
/// @copyright       2026 (C) David Wesch
/// @see             https://davidwesch.de
///
/// Released under the MIT License.
/// See: https://opensource.org/licenses/MIT

import 'dart:async';
import 'dart:math';

import 'package:chinese_vocab_scroller/data/map_data.dart';
import 'package:chinese_vocab_scroller/hf/hf_datatypes.dart';
import 'package:chinese_vocab_scroller/hf/hf_handler.dart';
import 'package:chinese_vocab_scroller/pages/homescreen.dart';
import 'package:chinese_vocab_scroller/loading_screen.dart';
import 'package:chinese_vocab_scroller/sound/sound_manager.dart';
import 'package:chinese_vocab_scroller/theme.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SoundManager().init();
  runApp(MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  SyncResult? _syncResult;
  late final DateTime beginning;
  double _syncProgress = 0;
  bool creatingMapData = false;
  late final Timer _syncTimer;
  Brightness brightness = .light;

  @override
  void initState() {
    super.initState();
    beginning = DateTime.now();
    _startTimer();
    _syncDataset();
  }

  void _syncDataset() {
    HfHandler()
        .storeLocally(
          true,
          onProgress: (double progress) {
            setState(() {
              _syncProgress = progress;
            });
          },
        )
        .then((r) {
          debugPrint('Sync result: $r');
          setState(() {
            creatingMapData = true;
          });
          MapData()
              .loadData()
              .then((_) {
                print('MapData loaded successfully.');
                setState(() {
                  _syncResult = r;
                  creatingMapData = false;
                });
              })
              .catchError((e) {
                debugPrint('Error loading MapData: $e');
              });
        })
        .catchError((e) {
          debugPrint('Error loading data: $e');
        });
  }

  void _startTimer() {
    _syncTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {});
      if (_syncResult != null) {
        timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    _syncTimer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = getTheme(context);
    return ProviderScope(
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        color: theme.colors.background,
        home: FTheme(
          data: theme,
          child: _syncResult == null
              ? FScaffold(
                  child: LoadingScreen(
                    beginning: beginning,
                    syncProgress: _syncProgress,
                    creatingMapData: creatingMapData,
                  ),
                )
              : Homescreen(),
        ),
      ),
    );
  }
}
