import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class CloudflareConnector {
  final String hostname = 'https://vocab-data.davidwesch.de';

  Future<String> getBody(String path) async {
    final url = '$hostname/$path';
    final response = await http.get(Uri.parse(url));
    if (response.statusCode == 200) {
      return response.body;
    } else {
      throw Exception('Failed to load data from $url');
    }
  }

  // Just write the file path. Not file name. You'll get the file.
  Future<File> downloadFile(String path) async {
    final url = '$hostname/$path';
    final response = await http.get(Uri.parse(url));
    if (response.statusCode == 200) {
      final bytes = response.bodyBytes;
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/$path');
      await file.writeAsBytes(bytes);
      return file;
    } else {
      throw Exception('Failed to download file from $url');
    }
  }

  Future<Map<String, String>> getCourseList() async {
    final manifest = await getBody('courses.txt');
    final lines = manifest.split('\n');
    final Map<String, String> courseList = {};
    for (final line in lines) {
      if (line.trim().isEmpty) continue;
      final parts = line.split('|');
      if (parts.length == 2) {
        courseList[parts[0].trim()] = parts[1].trim();
      }
    }
    return courseList;
  }
}
