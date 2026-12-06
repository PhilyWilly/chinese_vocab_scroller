import 'dart:convert';

import 'package:chinese_vocab_scroller/vocabs/cloudflare_connector.dart';
import 'package:chinese_vocab_scroller/vocabs/local_storage_connector.dart';
import 'package:chinese_vocab_scroller/vocabs/vocab_connector.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'connector_manager.g.dart';

const courses = 'courses.txt';

@Riverpod(keepAlive: true)
SharedPreferences sharedConnectors(Ref ref) =>
    throw UnimplementedError('Overridep in main()');

@Riverpod(keepAlive: true)
class ConnectorManager extends _$ConnectorManager {
  static const _vocabConnectorManagerData = 'connectorManager.data';

  SharedPreferences get _prefs => ref.read(sharedConnectorsProvider);

  @override
  VocabConnectorManagerData build() {
    Map<String, dynamic> jsonData = _loadState();
    return VocabConnectorManagerData.fromJson(jsonData);
  }

  bool setupDone = false;

  Future<void> setup() async {
    if (setupDone) return;
    final Map<String, String> courseList = await CloudflareConnector()
        .getCourseList();
    final List<VocabConnectorSettings> connectors = [];
    for (var course in courseList.keys) {
      print('Setting up VocabConnector for course: $course');
      final vocabConnector = VocabConnector(course);
      await vocabConnector.setup();
      connectors.add(
        VocabConnectorSettings(
          path: course,
          courseName: courseList[course]!,
          connector: vocabConnector,
          difficulty: vocabConnector.difficulty,
          syncState: await vocabConnector.syncState,
        ),
      );
    }
    state = state.copyWith(vocabConnectorSettings: connectors);
    setupDone = true;
  }

  void _saveState() {
    _prefs.setString(_vocabConnectorManagerData, jsonEncode(state.toJson()));
  }

  Map<String, dynamic> _loadState() {
    final jsonString = _prefs.getString(_vocabConnectorManagerData);
    if (jsonString != null) {
      return jsonDecode(jsonString) as Map<String, dynamic>;
    }
    return {};
  }

  void setCurrentCourse(String course) {
    state = state.copyWith(currentCourse: course);
    _saveState();
  }

  void setSyncState(String course, SyncState syncState) {
    final connectors = state.vocabConnectorSettings.map((connector) {
      if (connector.path == course) {
        return connector.copyWith(syncState: syncState);
      }
      return connector;
    }).toList();
    state = state.copyWith(vocabConnectorSettings: connectors);
    _saveState();
  }

  void setDifficulty(String course, Set<int> difficulty) {
    final connectors = state.vocabConnectorSettings.map((connector) {
      if (connector.path == course) {
        return connector.copyWith(difficulty: difficulty);
      }
      return connector;
    }).toList();
    state = state.copyWith(vocabConnectorSettings: connectors);
    _saveState();
  }
}

class VocabConnectorManagerData {
  const VocabConnectorManagerData({
    required this.currentCourse,
    required this.vocabConnectorSettings,
  });

  final String? currentCourse;
  final List<VocabConnectorSettings> vocabConnectorSettings;

  VocabConnector? get currentVocabConnector {
    if (currentCourse == null) return null;
    return vocabConnectorSettings
        .firstWhere((s) => s.path == currentCourse)
        .connector;
  }

  VocabConnectorSettings? get currentVocabConnectorSettings {
    if (currentCourse == null) return null;
    return vocabConnectorSettings.firstWhere((s) => s.path == currentCourse);
  }

  VocabConnectorSettings? vocabConnectorSettingsByPath(String path) {
    try {
      return vocabConnectorSettings.firstWhere((s) => s.path == path);
    } catch (e) {
      print('No connector found for path: $path');
      return null;
    }
  }

  VocabConnectorManagerData copyWith({
    String? currentCourse,
    List<VocabConnectorSettings>? vocabConnectorSettings,
  }) {
    return VocabConnectorManagerData(
      currentCourse: currentCourse ?? this.currentCourse,
      vocabConnectorSettings:
          vocabConnectorSettings ?? this.vocabConnectorSettings,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'currentCourse': currentCourse,
      'vocabConnectorSettings': vocabConnectorSettings
          .map((e) => e.toJson())
          .toList(),
    };
  }

  factory VocabConnectorManagerData.fromJson(Map<String, dynamic> json) {
    return VocabConnectorManagerData(
      currentCourse: json['currentCourse'],
      vocabConnectorSettings: ((json['vocabConnectorSettings'] ?? []) as List)
          .map((e) => VocabConnectorSettings.fromJson(e))
          .toList(),
    );
  }
}

class VocabConnectorSettings {
  final String path;
  final Set<int> difficulty;
  final SyncState syncState;
  final VocabConnector connector;
  final String courseName;

  VocabConnectorSettings({
    required this.path,
    required this.difficulty,
    required this.syncState,
    required this.connector,
    required this.courseName,
  });

  VocabConnectorSettings copyWith({
    String? path,
    Set<int>? difficulty,
    SyncState? syncState,
    VocabConnector? connector,
    String? courseName,
  }) {
    return VocabConnectorSettings(
      path: path ?? this.path,
      difficulty: difficulty ?? this.difficulty,
      syncState: syncState ?? this.syncState,
      connector: connector ?? this.connector,
      courseName: courseName ?? this.courseName,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'path': path,
      'difficulty': difficulty.toList(),
      'syncState': syncState.toString(),
      'courseName': courseName,
    };
  }

  factory VocabConnectorSettings.fromJson(Map<String, dynamic> json) {
    return VocabConnectorSettings(
      path: json['path'],
      difficulty: Set<int>.from(json['difficulty']),
      connector: VocabConnector(json['path']),
      syncState: SyncState.fromString(json['syncState']),
      courseName: json['courseName'],
    );
  }
}
