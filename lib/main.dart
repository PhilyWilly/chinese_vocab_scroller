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

import 'package:chinese_vocab_scroller/hf/hf_datatypes.dart';
import 'package:chinese_vocab_scroller/hf/hf_handler.dart';
import 'package:chinese_vocab_scroller/homescreen.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
  int _syncProgressDone = 0;
  int _syncProgressTotal = 0;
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
    syncDataset(
      concurrency: 8,
      onProgress: (done, total) {
        debugPrint('Sync progress: $done/$total');
        setState(() {
          _syncProgressDone = done;
          _syncProgressTotal = total;
        });
      },
    ).then((r) {
      debugPrint('Sync result: $r');
      setState(() {
        _syncResult = r;
      });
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
    _syncTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    print('Building MyApp with syncResult: $_syncResult');
    final brightnessTheme = brightness == .dark
        ? FTheme.neutral.light
        : FTheme.neutral.dark;
    final theme = brightnessTheme.touch;
    return MaterialApp(
      home: FTheme(
        data: theme,
        child: _syncResult == null
            ? FScaffold(
                child: LoadingScreen(
                  beginning: beginning,
                  syncProgressDone: _syncProgressDone,
                  syncProgressTotal: _syncProgressTotal,
                ),
              )
            : Homescreen(),
      ),
    );
  }
}

class LoadingScreen extends StatelessWidget {
  const new({
    super.key,
    required this.beginning,
    required this.syncProgressDone,
    required this.syncProgressTotal,
  });

  final DateTime beginning;
  final int syncProgressDone;
  final int syncProgressTotal;

  DateTime estimatedCompletion() {
    if (syncProgressDone == 0) return DateTime.now();
    final elapsed = DateTime.now().difference(beginning);
    final estimatedTotalDuration =
        elapsed * syncProgressTotal ~/ syncProgressDone;
    return beginning.add(estimatedTotalDuration);
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (syncProgressDone == 0)
            Column(
              children: [
                const FCircularProgress(),
                const SizedBox(height: 16),
                const Text('Syncing dataset...'),
              ],
            )
          else
            Column(
              children: [
                FDeterminateProgress(
                  value: syncProgressDone / syncProgressTotal,
                ),
                const SizedBox(height: 16),
                Text(
                  'Syncing dataset... ($syncProgressDone/$syncProgressTotal)',
                ),
                Text(
                  "Estimated completion in: ${(DateTime.now().difference(estimatedCompletion()) * -1).toString().split('.').first}",
                ),
              ],
            ),
        ],
      ),
    );
  }
}
