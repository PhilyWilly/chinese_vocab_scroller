enum SyncStatus {
  /// Repo unchanged since the last successful sync, nothing downloaded.
  upToDate,

  /// Repo changed (or first run) and everything is now downloaded.
  updated,

  /// No network / connection dropped. Existing local data is untouched and
  /// still usable; the next call resumes where this one stopped.
  offline,
}

class SyncResult {
  final SyncStatus status;

  /// Commit hash of the local copy (null if nothing was ever synced).
  final String? commit;
  final int downloaded;
  final int deleted;

  const SyncResult(this.status, this.commit, this.downloaded, this.deleted);

  @override
  String toString() =>
      'SyncResult($status, commit: $commit, downloaded: $downloaded, deleted: $deleted)';
}
