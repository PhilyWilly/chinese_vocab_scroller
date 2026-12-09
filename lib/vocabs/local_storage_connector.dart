import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:vocab_scroller/application_documents_directory.dart';
import 'package:zstandard/zstandard.dart';

const String defaultStateFileContent = '{}';

class LocalStorageConnector {
  final String vocabPath;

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
  }

  Future<bool> isDownloaded(String path) async {
    final file = await getFile(path);
    if (file == null || !await file.exists()) {
      return false;
    }
    return true;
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
  }

  Future<List<String>> listFiles({bool recursive = false}) async {
    await setup();
    final directory = Directory(_path);
    final files = await directory.list(recursive: recursive).toList();
    return files
        .whereType<File>()
        .map((file) => file.path.split("$vocabPath/").last)
        .toList();
  }

  Future<void> deleteFile(String fileName) async {
    final file = await getFile(fileName);
    if (file == null) return;
    if (!await file.exists()) return;
    await file.delete();
  }

  Future<void> deleteAllFiles({String? extension}) async {
    await setup();
    final directory = Directory(_path);
    final files = await directory.list(recursive: true).toList();
    for (final file in files) {
      if (file is File) {
        if (extension == null || file.path.endsWith(extension)) {
          await file.delete();
        }
      }
    }
  }

  Future<Map<String, List<String>>> getSchema() async {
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
    final Map<String, List<String>> typedSchema = {};
    for (final entry in schema.entries) {
      if (entry.value is List) {
        typedSchema[entry.key] = entry.value.cast<String>();
      }
    }
    return typedSchema;
  }
}
