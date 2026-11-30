import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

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
