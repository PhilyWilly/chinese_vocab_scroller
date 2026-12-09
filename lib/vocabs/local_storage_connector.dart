import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:chinese_vocab_scroller/application_documents_directory.dart';
import 'package:hive/hive.dart';
import 'package:zstandard/zstandard.dart';

const String defaultStateFileContent = '{}';
const String hiveFileName = 'local_storage_connector_state';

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

class LocalStorageConnector {
  final String vocabPath;
  late final Box storageBox;
  String get hiveBoxName => "$vocabPath/$hiveFileName";

  LocalStorageConnector(this.vocabPath);

  String get _path {
    final dir = ApplicationDocumentsDirectory.path;
    return '${dir.path}/$vocabPath';
  }

  Future<void> setup() async {
    final directory = Directory(_path);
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

  Future<File?> getFile(String fileName) async {
    await setup();
    final filePath = _path;
    final file = File('$filePath/$fileName');
    if (await file.exists()) {
      return file;
    }
    return null;
  }

  Future<void> setFile(String fileName, String content) async {
    await setup();
    final filePath = _path;
    final file = File('$filePath/$fileName');
    await file.writeAsString(content);
    await setFileState(file.path, FileState.downloaded);
  }

  Future<List<String>> listFiles({bool recursive = false}) async {
    await setup();
    final directory = Directory(_path);
    final files = await directory.list(recursive: recursive).toList();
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
    setFileState(file.path, FileState.deleted);
  }

  Future<void> deleteAllFiles({String? extension}) async {
    await setup();
    final directory = Directory(_path);
    final files = await directory.list(recursive: true).toList();
    for (final file in files) {
      if (file is File) {
        if (extension == null || file.path.endsWith(extension)) {
          await file.delete();
          setFileState(file.path, FileState.deleted);
        }
      }
    }
  }

  Future<Map<String, dynamic>> getSchema() async {
    final schemaFile = await getFile('schema.json.zst');
    if (schemaFile == null || !await schemaFile.exists()) {
      return {};
    }
    final Uint8List compressedContent = await schemaFile.readAsBytes();
    final Uint8List? content = await Zstandard().decompress(compressedContent);
    if (content == null) {
      print('Failed to decompress schema file at $vocabPath/schema.json.zst');
      return {};
    }
    final String contentString = utf8.decode(content);
    final Map<String, dynamic> schema = jsonDecode(contentString);
    return schema;
  }
}
