import 'dart:io';

import 'package:chinese_vocab_scroller/hf/hf_datatypes.dart';

abstract interface class DataProviderInterface {
  /// Getters
  Future<File> getParquetFilePath();
  Future<File> getAudioFilePath(String id);

  /// Methods
  /// Set up the HFInterface, including downloading and storing the parquet locally.
  Future<void> setup();
}

abstract interface class OfflineDataProviderInterface
    implements DataProviderInterface {
  bool isStoringLocally();
  Future<SyncResult> storeLocally(
    bool store, {
    Function(double progress)? onProgress,
  });
}
