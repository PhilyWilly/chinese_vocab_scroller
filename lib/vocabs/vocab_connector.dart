import 'dart:io';

import 'package:chinese_vocab_scroller/vocabs/cloudflare_connector.dart';
import 'package:chinese_vocab_scroller/vocabs/local_storage_connector.dart';

const String schemaFileName = 'schema.json.zst';

class VocabConnector {
  final CloudflareConnector _cloudflareConnector = CloudflareConnector();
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

  Future<SyncState> get syncState => _localStorageConnector.getSyncState();
  Set<int> get difficulty => _localStorageConnector.getDifficulty();

  VocabConnector(String path)
    : vocabPath = path.endsWith('/')
          ? path.split('/').where((e) => e.isNotEmpty).join('/')
          : path,
      _localStorageConnector = LocalStorageConnector(path);

  Future<void> setup() async {
    if (setupDone) return;
    await _localStorageConnector.setup();
    serverFileNames = await _listServerFiles();
    final SyncState syncState = await _localStorageConnector.getSyncState();
    await setSyncState(syncState);
    print("Server files: $serverFileNames");
    print(
      "All files in directory: ${await _localStorageConnector.listFiles()}",
    );
    setupDone = true;
  }

  Future<void> setSyncState(SyncState state) async {
    await _localStorageConnector.setSyncState(state);
    switch (state) {
      case SyncState.syncNothing:
        await _deleteEveryLocalFile();
        break;
      case SyncState.syncDb:
        await _getDbFile();
        await _deleteAudioRelated();
        break;
      case SyncState.syncAll:
        await _getDbFile();
        await _getAudioRelated();
        break;
    }
  }

  Future<File> getDatabaseFile() async {
    final syncState = await _localStorageConnector.getSyncState();
    if (syncState == SyncState.syncNothing) {
      throw Exception(
        'Database file is not synced. Please sync the database first.',
      );
    }
    final dbFile = await _getFile(dbFileName);
    if (dbFile == null) {
      throw Exception('Database file not found or failed to download.');
    }
    return dbFile;
  }

  Future<File> getAudioFile(String filePath) async {
    final syncState = await _localStorageConnector.getSyncState();
    switch (syncState) {
      case SyncState.syncNothing:
        throw Exception(
          'Audio files are not synced. Please sync the audio files first.',
        );
      case SyncState.syncDb:
        throw Exception(
          'Audio files are not synced. Please sync the audio files first.',
        );
      case SyncState.syncAll:
        final audioFile = await _getFile(filePath);
        if (audioFile == null) {
          throw Exception('Audio file not found or failed to download.');
        }
        return audioFile;
    }
  }

  Future<File> _getAudioFromServer(String filePath) async {
    final audioFile = await _cloudflareConnector.downloadFile(
      '$vocabPath/$filePath',
    );
    return audioFile;
  }

  Future<List<String>> _listServerFiles() async {
    try {
      final manifest = await _cloudflareConnector.getBody(
        '$vocabPath/files.txt',
      );
      return manifest.split('\n').where((file) => file.isNotEmpty).toList();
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
