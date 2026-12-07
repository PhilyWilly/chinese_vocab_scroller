import 'dart:io';

import 'package:path_provider/path_provider.dart';

class ApplicationDocumentsDirectory {
  static late final Directory path;

  static Future<void> ensureInitialized() async {
    path = await getApplicationDocumentsDirectory();
  }
}
