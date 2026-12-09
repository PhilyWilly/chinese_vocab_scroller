import 'dart:io';

import 'package:vocab_scroller/application_documents_directory.dart';
import 'package:http/http.dart' as http;
import 'package:vocab_scroller/vocabs/course_config.dart';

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
      return file;
    } catch (e) {
      if (await file.exists()) {
        await file.delete();
      }
      print('Error downloading file from $url: $e');
      rethrow;
    }
  }

  Future<List<CourseConfig>> getCourseList() async {
    final manifest = await getBody('courses.yaml');
    return parseCourseList(manifest);
  }
}
