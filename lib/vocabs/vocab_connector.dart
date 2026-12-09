import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:chinese_vocab_scroller/application_documents_directory.dart';
import 'package:chinese_vocab_scroller/data/connector_manager.dart';
import 'package:chinese_vocab_scroller/vocabs/cloudflare_connector.dart';
import 'package:chinese_vocab_scroller/vocabs/local_storage_connector.dart';
import 'package:chinese_vocab_scroller/vocabs/metadata_connector.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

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
    print(
      'Local files after sync goal change: ${await _localStorageConnector.listFiles(recursive: true)}',
    );
  }

  Future<File> getDatabaseFile() async {
    final dbFile = await _getFile(dbFileName);
    if (dbFile == null) {
      throw Exception('Database file not found or failed to download.');
    }
    return dbFile;
  }

  Future<File> getAudioFile(String filePath) async {
    final localAudioFile = await _getAudioFromLocalStorage(filePath);
    if (localAudioFile != null && localAudioFile.existsSync()) {
      print('Found audio file in local storage: ${localAudioFile.path}');
      return localAudioFile;
    }
    final cloudAudioFile = await _getAudioFromServer(filePath);
    if (cloudAudioFile != null && cloudAudioFile.existsSync()) {
      print('Found audio file in cloud: ${cloudAudioFile.path}');
      return cloudAudioFile;
    }
    print('Audio file not found in local storage or cloud: $filePath');
    throw Exception('Audio file not found: $filePath');
  }

  Future<File?> _getAudioFromServer(String filePath) async {
    try {
      final url =
          "https://huggingface.co/datasets/no7z/hsk-sentences-audio/resolve/main/$filePath?download=true";
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final dir = ApplicationDocumentsDirectory.path;
        final file = File('${dir.path}/$vocabPath/$filePath');
        await file.create(recursive: true);
        await file.writeAsBytes(response.bodyBytes);
        return file;
      } else {
        print(
          'Failed to download audio file from server: $url, status code: ${response.statusCode}',
        );
        return null;
      }
    } catch (e) {
      print('Error downloading audio file from server: $filePath, error: $e');
      return null;
    }
  }

  Future<File?> _getAudioFromLocalStorage(String filePath) async {
    final localFile = await _localStorageConnector.getFile(filePath);
    return localFile;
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
    await _getEveryAudioFile();
  }

  Future<void> _getSchemaFile() async {
    await _getFile(schemaFileName);
  }

  Future<void> _getDbFile() async {
    await _getFile(dbFileName);
  }

  Future<void> _getEveryAudioFile() async {
    // Step 1: Check if zips were already downloaded.
    final Map<String, dynamic> schema = await _localStorageConnector
        .getSchema();
    final Iterable<String> downloadedZips = schema.keys.where(
      (key) => key.endsWith('.zip'),
    );
    final List<String> toDownloadFiles = await MetadataConnector().getFileList(
      vocabPath,
    );
    final Iterable<String> cloudDownloadZips = toDownloadFiles.where(
      (file) => file.endsWith('.zip'),
    );
    print('Downloaded zips: $downloadedZips');
    print('Cloud zips: $cloudDownloadZips');
    final Iterable<String> zipsToDownload = cloudDownloadZips.where(
      (zip) => !downloadedZips.contains(zip),
    );
    final Iterable<String> zipsToDelete = downloadedZips.where(
      (zip) => !cloudDownloadZips.contains(zip),
    );
    print('Zips to download: $zipsToDownload');
    print('Zips to delete: $zipsToDelete');
    if (zipsToDelete.isEmpty && zipsToDownload.isEmpty) {
      print('All zip files are already downloaded and up to date.');
      return;
    }
    // Step 2: Delete zips that are no longer needed.
    for (final zip in zipsToDelete) {
      await _deleteFile(zip);
      for (final file in schema[zip]) {
        await _deleteFile(file);
      }
      print('Deleted $zip and its contents from local storage.');
    }
    // Step 3: Download zips.
    for (final zip in zipsToDownload) {
      await _getFile(zip);
    }
    // Step 4: Unzip the files and store them in local storage.
    for (final zip in zipsToDownload) {
      final zipFile = await _localStorageConnector.getFile(zip);
      if (zipFile == null || !await zipFile.exists()) {
        print('Zip file not found after download: $zip');
        continue;
      }
      final bytes = await zipFile.readAsBytes();
      final archive = ZipDecoder().decodeBytes(bytes);
      for (final file in archive) {
        if (file.isFile) {
          final filename = file.name;
          final Uint8List data = file.content;
          final String localPath =
              '${ApplicationDocumentsDirectory.path.path}/$vocabPath/$filename';
          final localFile = File(localPath);
          await localFile.create(recursive: true);
          await localFile.writeAsBytes(data);
          print('Extracted and saved $filename from $zip to local storage.');
        }
      }
    }
    // Step 5: Download schema file.
    await _getSchemaFile();
    // Step 6: Delete the zip files after unzipping.
    await _deleteEveryZipFile();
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
    await _localStorageConnector.deleteAllFiles(extension: '.mp3');
  }

  Future<void> _deleteEveryZipFile() async {
    await _localStorageConnector.deleteAllFiles(extension: '.zip');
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
