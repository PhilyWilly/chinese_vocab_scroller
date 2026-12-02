// ignore_for_file: constant_identifier_names

import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

const int roundBy = 2;

class LoadingScreen extends StatelessWidget {
  const new({
    super.key,
    required this.beginning,
    required this.syncProgress,
    required this.creatingMapData,
  });

  final DateTime beginning;
  final double syncProgress;
  final bool creatingMapData;

  DateTime estimatedCompletion() {
    if (syncProgress == 1) return DateTime.now();
    final elapsed = DateTime.now().difference(beginning);
    final estimatedTotalDuration =
        elapsed *
        (1 / syncProgress); // Estimate total duration based on progress
    return beginning.add(estimatedTotalDuration);
  }

  double get prettySyncProgressDone =>
      (syncProgress * pow(10, roundBy + 2)).round() / pow(10, roundBy);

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
    if (syncProgress <= 0) {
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
            'Syncing dataset... ($prettySyncProgressDone%)\n'
            'Estimated time remaining: $minutesRemaining:$secondsRemaining',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
