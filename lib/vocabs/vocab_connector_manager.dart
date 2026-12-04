import 'package:chinese_vocab_scroller/vocabs/vocab_connector.dart';

class VocabConnectorManager {
  static final VocabConnectorManager _instance =
      VocabConnectorManager._internal();

  factory VocabConnectorManager() {
    return _instance;
  }

  VocabConnectorManager._internal();

  final Map<String, String> courseList = {};
  String? currentCourse;
  VocabConnector? currentVocabConnector;

  Future<void> setup() async {
    VocabConnector vocabConnector = VocabConnector('chinese/no7z');
    await vocabConnector.setup();
    currentCourse = 'chinese/no7z';
    currentVocabConnector = vocabConnector;
  }
}
