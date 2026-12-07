import 'dart:io';

import 'package:chinese_vocab_scroller/application_documents_directory.dart';
import 'package:http/http.dart' as http;

const bool productionMode = true;
const List<String> nonProductionKeywords = [
  'test',
  'dev',
  'debug',
  'deprecated',
];

class CloudflareConnector {
  final String hostname = 'https://vocab-data.davidwesch.de';

  Future<String> getBody(String path) async {
    final url = '$hostname/$path';
    try {
      final response = await http.get(Uri.parse(url));
      print('Fetching data from $url, status code: ${response.statusCode}');
      if (response.statusCode == 200) {
        return response.body;
      } else {
        throw Exception('Failed to load data from $url');
      }
    } catch (e) {
      print('Error fetching data from $url: $e');
      rethrow;
    }
  }

  // Just write the file path. Not file name. You'll get the file.
  Future<File> downloadFile(String path) async {
    final url = '$hostname/$path';
    final dir = ApplicationDocumentsDirectory.path;
    final file = File('${dir.path}/$path');
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode != 200) {
        throw Exception('Failed to download file from $url');
      }
      final bytes = response.bodyBytes;
      final file = File('${dir.path}/$path');
      await file.writeAsBytes(bytes);
      print('Fetching file from $url to ${file.path}');
      return file;
    } catch (e) {
      if (await file.exists()) {
        await file.delete();
      }
      print('Error downloading file from $url: $e');
      rethrow;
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
        final String courseName = parts[0].trim();
        final String coursePath = parts[1].trim();
        if (productionMode &&
            nonProductionKeywords.any(
              (keyword) =>
                  courseName.toLowerCase().contains(keyword) ||
                  coursePath.toLowerCase().contains(keyword),
            )) {
          print(
            'Skipping non-production course: $courseName at $coursePath (production mode is enabled)',
          );
          continue;
        }
        courseList[parts[1].trim()] = parts[0].trim();
      }
    }
    return courseList;
  }
}
