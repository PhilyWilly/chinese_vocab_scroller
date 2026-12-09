import 'dart:convert';
import 'dart:io';

import 'package:chinese_vocab_scroller/vocabs/cloudflare_connector.dart';
import 'package:chinese_vocab_scroller/vocabs/local_storage_connector.dart';

const String coursesFileName = 'courses.json';
const String filesFileName = 'files.txt';

class MetadataConnector {
  static final MetadataConnector _instance = MetadataConnector._internal();

  factory MetadataConnector() {
    return _instance;
  }

  MetadataConnector._internal();

  bool _gotFileList = false;
  bool _gotCourseList = false;

  final CloudflareConnector _cloudflareConnector = CloudflareConnector();
  final LocalStorageConnector _localStorageConnector = LocalStorageConnector(
    '',
  );

  Future<void> setup() async {
    await _localStorageConnector.setup();
  }

  Future<List<String>> getFileList(String path) async {
    final List<String> fileList = await _getFileList(path);
    if (fileList.isNotEmpty) {
      _gotFileList = true;
    }
    return fileList;
  }

  Future<List<String>> _getFileList(String path) async {
    final List<String> localFileList = await _getFileListFromLocal(path);
    if (_gotFileList) {
      return localFileList;
    }
    final List<String> cloudFileList = await _getFileListFromCloud(path);
    print('Local file list: $localFileList');
    print('Cloud file list: $cloudFileList');
    if (cloudFileList.isEmpty) {
      return localFileList;
    }
    if (localFileList != cloudFileList) {
      await _localStorageConnector.setFile(
        "$path/$filesFileName",
        cloudFileList.join('\n'),
      );
    }

    return cloudFileList;
  }

  Future<Map<String, String>> getCourseList() async {
    final Map<String, String> courseList = await _getCourseList();
    if (courseList.isNotEmpty) {
      _gotCourseList = true;
    }
    return courseList;
  }

  Future<Map<String, String>> _getCourseList() async {
    Map<String, String> localCourseList = await _getCourseListFromLocal();
    if (_gotCourseList) {
      return localCourseList;
    }
    Map<String, String> cloudCourseList = await _getCourseListFromCloud();
    print('Local course list: $localCourseList');
    print('Cloud course list: $cloudCourseList');

    if (cloudCourseList.isEmpty) {
      return localCourseList;
    }
    if (localCourseList != cloudCourseList) {
      await _localStorageConnector.setFile(
        coursesFileName,
        jsonEncode(cloudCourseList),
      );
    }

    return cloudCourseList;
  }

  Future<List<String>> _getFileListFromCloud(String path) async {
    try {
      final manifest = await _cloudflareConnector.getBody(
        '$path/$filesFileName',
      );
      return _parseFileList(manifest);
    } catch (e) {
      print('Error fetching file list from cloud: $e');
      return [];
    }
  }

  Future<List<String>> _getFileListFromLocal(String path) async {
    final File? localMetadataFile = await _localStorageConnector.getFile(
      "$path/$filesFileName",
    );
    if (localMetadataFile == null || !localMetadataFile.existsSync()) {
      return [];
    }
    final String localMetadataContent = await localMetadataFile.readAsString();
    final List<String> localMetadata = _parseFileList(localMetadataContent);
    return localMetadata;
  }

  List<String> _parseFileList(String content) {
    return content.split('\n').where((file) => file.isNotEmpty).toList();
  }

  Future<Map<String, String>> _getCourseListFromCloud() async {
    try {
      return await _cloudflareConnector.getCourseList();
    } catch (e) {
      print('Error fetching course list from cloud: $e');
      return {};
    }
  }

  Future<Map<String, String>> _getCourseListFromLocal() async {
    final File? localMetadataFile = await _localStorageConnector.getFile(
      coursesFileName,
    );
    if (localMetadataFile == null || !localMetadataFile.existsSync()) {
      return {};
    }
    final String localMetadataContent = await localMetadataFile.readAsString();
    return Map<String, String>.from(jsonDecode(localMetadataContent));
  }
}
