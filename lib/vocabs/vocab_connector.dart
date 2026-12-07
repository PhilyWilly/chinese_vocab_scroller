import 'dart:io';

import 'package:chinese_vocab_scroller/data/connector_manager.dart';
import 'package:chinese_vocab_scroller/vocabs/cloudflare_connector.dart';
import 'package:chinese_vocab_scroller/vocabs/local_storage_connector.dart';
import 'package:chinese_vocab_scroller/vocabs/metadata_connector.dart';

const String schemaFileName = 'schema.json.zst';

class VocabConnector {
  final CloudflareConnector _cloudflareConnector = CloudflareConnector();
  final MetadataConnector _metadataConnector = MetadataConnector();
  final LocalStorageConnector _localStorageConnector;

  bool setupDone = false;

  final String vocabPath; // Never ends with a slash, e.g., "chinese/no7z"
  String get url => 'https://vocab-data.davidwesch.de/$vocabPath';
  String get dbFilePath => '$vocabPath/$dbFileName';

  String get dbFileName => serverFileNames.firstWhere(
    (file) => file.endsWith('.db'),
    orElse: () => '',
  );

  late final List<String> serverFileNames;

  VocabConnector(String path)
    : vocabPath = path.endsWith('/')
          ? path.split('/').where((e) => e.isNotEmpty).join('/')
          : path,
      _localStorageConnector = LocalStorageConnector(path);

  Future<void> setup() async {
    if (setupDone) return;
    await _localStorageConnector.setup();
    serverFileNames = await _listServerFiles();
    print("Server files: $serverFileNames");
    print(
      "All files in directory: ${await _localStorageConnector.listFiles()}",
    );
    setupDone = true;
  }

  Future<void> setSyncGoal(
    SyncGoal goal, {
    required void Function(SyncState) setSyncState,
    required SyncState Function() getSyncState,
  }) async {
    // Set syncing to true after download, and set it to false before deletion
    setSyncState(getSyncState().copyWith(isSyncing: true));
    switch (goal) {
      case SyncGoal.syncNothing:
        setSyncState(
          getSyncState().copyWith(syncedDb: false, syncedAudio: false),
        );
        await _deleteEveryLocalFile();
        break;
      case SyncGoal.syncDb:
        await _getDbFile();
        setSyncState(getSyncState().copyWith(syncedDb: true));
        setSyncState(getSyncState().copyWith(syncedAudio: false));
        await _deleteAudioRelated();

        break;
      case SyncGoal.syncAll:
        await _getDbFile();
        setSyncState(getSyncState().copyWith(syncedDb: true));
        await _getAudioRelated();
        setSyncState(getSyncState().copyWith(syncedAudio: true));
        break;
    }
    setSyncState(getSyncState().copyWith(isSyncing: false));
  }

  Future<File> getDatabaseFile() async {
    final dbFile = await _getFile(dbFileName);
    if (dbFile == null) {
      throw Exception('Database file not found or failed to download.');
    }
    return dbFile;
  }

  Future<File> getAudioFile(String filePath) async {
    throw Exception('Not Implemented yet...');
    // TODO
  }

  Future<File> _getAudioFromServer(String filePath) async {
    final audioFile = await _cloudflareConnector.downloadFile(
      '$vocabPath/$filePath',
    );
    return audioFile;
  }

  Future<List<String>> _listServerFiles() async {
    try {
      final List<String> files = await _metadataConnector.getFileList(
        vocabPath,
      );
      return files;
    } catch (e) {
      print('Error fetching file list: $e');
      return [];
    }
  }

  Future<void> _getAudioRelated() async {
    await _getSchemaFile();
    await _getEveryAudioFile();
  }

  Future<void> _getSchemaFile() async {
    await _getFile(schemaFileName);
  }

  Future<void> _getDbFile() async {
    await _getFile(dbFileName);
  }

  Future<void> _getEveryAudioFile() async {
    final List<File> zipFile = [];
    for (final fileName in serverFileNames) {
      if (fileName.endsWith('.zip')) {
        final file = await _getFile(fileName);
        if (file != null) {
          zipFile.add(file);
        }
      }
    }
    throw Exception('Not Implemented yet...');
  }

  Future<File?> _getFile(String fileName) async {
    final fileState = await _localStorageConnector.getFileState(fileName);
    if (fileState.isDownloaded) {
      print('$fileName is already downloaded.');
      final localFile = await _localStorageConnector.getFile(fileName);
      return localFile;
    }
    await _localStorageConnector.setFileState(fileName, FileState.pending);
    try {
      await _localStorageConnector.setFileState(
        fileName,
        FileState.downloading,
      );
      print('Downloading $fileName from server...');
      final downloadedFile = await _cloudflareConnector.downloadFile(
        '$vocabPath/$fileName',
      );
      await _localStorageConnector.setFileState(fileName, FileState.downloaded);
      print('Downloaded and saved $fileName to local storage.');
      return downloadedFile;
    } catch (e) {
      print('Error downloading $fileName: $e');
      await _localStorageConnector.setFileState(fileName, FileState.failed);
      return null;
    }
  }

  Future<void> _deleteEveryLocalFile() async {
    final localFiles = await _localStorageConnector.listFiles();
    for (final fileName in localFiles) {
      await _deleteFile(fileName);
      print('Deleted $fileName from local storage.');
    }
  }

  Future<void> _deleteAudioRelated() async {
    await _deleteEveryAudioFile();
    await _deleteEveryZipFile();
    await _deleteSchema();
  }

  Future<void> _deleteEveryAudioFile() async {
    final localFiles = await _localStorageConnector.listFiles();
    for (final fileName in localFiles) {
      if (fileName.endsWith('.mp3')) {
        await _deleteFile(fileName);
        print('Deleted $fileName from local storage.');
      }
    }
  }

  Future<void> _deleteEveryZipFile() async {
    final localFiles = await _localStorageConnector.listFiles();
    for (final fileName in localFiles) {
      if (fileName.endsWith('.zip')) {
        await _deleteFile(fileName);
        print('Deleted $fileName from local storage.');
      }
    }
  }

  Future<void> _deleteSchema() async {
    final localFiles = await _localStorageConnector.listFiles();
    for (final fileName in localFiles) {
      if (fileName.contains(schemaFileName)) {
        await _deleteFile(fileName);
        print('Deleted $fileName from local storage.');
      }
    }
  }

  Future<void> _deleteFile(String fileName) async {
    await _localStorageConnector.deleteFile(fileName);
    await _localStorageConnector.setFileState(fileName, FileState.deleted);
  }
}
