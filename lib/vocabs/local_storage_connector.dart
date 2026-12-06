import 'dart:io';

import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';

const String defaultStateFileContent = '{}';
const String hiveFileName = 'local_storage_connector_state';
const Set<int> defaultDifficulty = {1};

enum FileState {
  noEntry("no_entry"),
  notExpected("not_expected"),
  pending("pending"),
  downloading("downloading"),
  downloaded("downloaded"),
  failed("failed"),
  deleted("deleted");

  final String key;
  const FileState(this.key);

  static FileState fromString(String value) {
    for (var state in FileState.values) {
      if (state.key == value) {
        return state;
      }
    }
    return FileState.noEntry;
  }

  bool get isDownloaded => this == FileState.downloaded;
}

enum SyncState {
  syncNothing("sync_nothing"),
  syncDb("sync_db"),
  syncAll("sync_all");

  final String key;
  const SyncState(this.key);

  static SyncState fromString(String value) {
    for (var state in SyncState.values) {
      if (state.key == value) {
        return state;
      }
    }
    return SyncState.syncNothing;
  }

  String displayName() {
    switch (this) {
      case SyncState.syncNothing:
        return 'Not Usable';
      case SyncState.syncDb:
        return 'Usable';
      case SyncState.syncAll:
        return 'Downloaded';
    }
  }
}

class LocalStorageConnector {
  final String vocabPath;
  late final Box storageBox;
  String get hiveBoxName => "$vocabPath/$hiveFileName";

  LocalStorageConnector(this.vocabPath);

  Future<String> _path() async {
    final dir = await getApplicationDocumentsDirectory();
    return '${dir.path}/$vocabPath';
  }

  Future<void> setup() async {
    final directory = Directory(await _path());
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    if (!Hive.isBoxOpen(hiveBoxName)) {
      await Hive.openBox(hiveBoxName);
      storageBox = Hive.box(hiveBoxName);
    }
  }

  Future<void> setFileState(String path, FileState state) async {
    storageBox.put(path, state.key);
  }

  Future<FileState> getFileState(String path) async {
    final state = storageBox.get(path);
    if (state is String) {
      return FileState.fromString(state);
    }
    if (state is FileState) {
      return state;
    }
    return FileState.noEntry;
  }

  Future<void> setSyncState(SyncState state) async {
    storageBox.put('syncState', state.key);
  }

  Future<SyncState> getSyncState() async {
    final state = storageBox.get('syncState');
    if (state is String) {
      return SyncState.fromString(state);
    }
    if (state is SyncState) {
      return state;
    }
    return SyncState.syncNothing;
  }

  Future<void> setDifficulty(Set<int> difficulty) async {
    storageBox.put('difficulty', difficulty);
  }

  Set<int> getDifficulty() {
    final difficulty = storageBox.get('difficulty');
    if (difficulty is Set<int>) {
      return difficulty;
    }
    return defaultDifficulty; // Default difficulty
  }

  Future<File?> getFile(String fileName) async {
    await setup();
    final filePath = await _path();
    final file = File('$filePath/$fileName');
    if (await file.exists()) {
      return file;
    }
    return null;
  }

  Future<List<String>> listFiles() async {
    await setup();
    final directory = Directory(await _path());
    final files = await directory.list().toList();
    return files
        .whereType<File>()
        .map((file) {
          final String filePath = file.path;
          final String fileName = filePath.split('/').last;
          return fileName;
        })
        .where((fileName) => !fileName.contains(hiveFileName))
        .toList();
  }

  Future<void> deleteFile(String fileName) async {
    final file = await getFile(fileName);
    if (file == null) return;
    if (!await file.exists()) return;
    await file.delete();
  }
}
