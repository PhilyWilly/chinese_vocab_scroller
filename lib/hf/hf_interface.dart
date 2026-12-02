abstract interface class DataProviderInterface {
  /// Getters
  Future<String> getParquetFilePath();
  Future<String> getAudioFilePath(String id);

  /// Methods
  /// Set up the HFInterface, including downloading and storing the parquet locally.
  Future<void> setup();
}

abstract interface class OfflineDataProviderInterface
    implements DataProviderInterface {
  bool isStoringLocally();
  Future<void> storeLocally(
    bool store, {
    Function(double progress)? onProgress,
  });
}
