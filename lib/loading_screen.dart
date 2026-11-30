// ignore_for_file: constant_identifier_names

import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

class LoadingScreen extends StatelessWidget {
  const new({
    super.key,
    required this.beginning,
    required this.syncProgressDone,
    required this.syncProgressTotal,
    required this.creatingMapData,
  });

  final DateTime beginning;
  final int syncProgressDone;
  final int syncProgressTotal;
  final bool creatingMapData;

  DateTime estimatedCompletion() {
    if (syncProgressDone == 0) return DateTime.now();
    final elapsed = DateTime.now().difference(beginning);
    final estimatedTotalDuration =
        elapsed * syncProgressTotal ~/ syncProgressDone;
    return beginning.add(estimatedTotalDuration);
  }

  @override
  Widget build(BuildContext context) {
    if (creatingMapData) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            FCircularProgress(),
            SizedBox(height: 16),
            Text('Creating Map Data...'),
          ],
        ),
      );
    }
    if (syncProgressDone <= 0) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            FCircularProgress(),
            SizedBox(height: 16),
            Text('Reaching out to Hugging Face...'),
          ],
        ),
      );
    }
    final estimatedCompletionTime = estimatedCompletion();
    final timeRemaining = estimatedCompletionTime.difference(DateTime.now());
    final minutesRemaining = timeRemaining.inMinutes;
    final secondsRemaining = timeRemaining.inSeconds % 60;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const FCircularProgress(),
          const SizedBox(height: 16),
          Text(
            'Syncing dataset... (${syncProgressDone / syncProgressTotal})\n'
            'Estimated time remaining: $minutesRemaining:$secondsRemaining',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
