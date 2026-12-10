import 'dart:convert';
import 'dart:io';

import 'package:vocab_scroller/vocabs/cloudflare_connector.dart';
import 'package:vocab_scroller/vocabs/course_config.dart';
import 'package:vocab_scroller/vocabs/local_storage_connector.dart';

const String coursesFileName = 'courses.yaml';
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

    _gotFileList = true;

    if (localFileList != cloudFileList) {
      await _localStorageConnector.setFile(
        "$path/$filesFileName",
        cloudFileList.join('\n'),
      );
    }

    return cloudFileList;
  }

  Future<CourseConfig?> getCourseConfig(String path) async {
    final List<CourseConfig> courseList = await getCourseList();
    for (final course in courseList) {
      if (course.path == path) {
        return course;
      }
    }
    return null;
  }

  Future<List<CourseConfig>> getCourseList() async {
    final String localCourseList = await _getCourseListFromLocal();
    if (_gotCourseList) {
      return parseCourseList(localCourseList);
    }
    final String cloudCourseList = await _getCourseListFromCloud();
    print('Local course list: ${localCourseList.isNotEmpty}');
    print('Cloud course list: ${cloudCourseList.isNotEmpty}');

    if (cloudCourseList.isEmpty) {
      return parseCourseList(localCourseList);
    }

    _gotCourseList = true;

    if (localCourseList != cloudCourseList) {
      await _localStorageConnector.setFile(coursesFileName, cloudCourseList);
    }

    return parseCourseList(cloudCourseList);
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

  Future<String> _getCourseListFromCloud() async {
    try {
      return await _cloudflareConnector.getBody(coursesFileName);
    } catch (e) {
      print('Error fetching course list from cloud: $e');
      return '';
    }
  }

  Future<String> _getCourseListFromLocal() async {
    final File? localMetadataFile = await _localStorageConnector.getFile(
      coursesFileName,
    );
    if (localMetadataFile == null || !localMetadataFile.existsSync()) {
      return '';
    }
    final String localMetadataContent = await localMetadataFile.readAsString(
      encoding: utf8,
    );
    return localMetadataContent;
  }
}
