import 'dart:convert';

import 'package:chinese_vocab_scroller/vocabs/cloudflare_connector.dart';
import 'package:chinese_vocab_scroller/vocabs/vocab_connector.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'connector_manager.g.dart';

const courses = 'courses.txt';

const SyncState defaultSyncState = SyncState.syncNothing;
const Set<int> defaultDifficulty = {1};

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
    print('Setting up ConnectorManager...');
    await _setupVocabConnectorSettings();
    _verifyCurrentCourse();
    setupDone = true;
  }

  Future<void> _setupVocabConnectorSettings() async {
    final Map<String, String> courseList = await CloudflareConnector()
        .getCourseList();
    final List<VocabConnectorSettings> connectors = [];
    for (final String course in courseList.keys) {
      final VocabConnectorSettings? existingConnector = state
          .vocabConnectorSettingsByPath(course);
      if (existingConnector != null) {
        await existingConnector.connector.setup(existingConnector.syncState);
        connectors.add(existingConnector);
        continue;
      }
      final vocabConnector = VocabConnector(course);
      await vocabConnector.setup(defaultSyncState);
      connectors.add(
        VocabConnectorSettings(
          path: course,
          courseName: courseList[course]!,
          connector: vocabConnector,
          difficulty: defaultDifficulty,
          syncState: defaultSyncState,
        ),
      );
    }
    state = state.copyWith(vocabConnectorSettings: connectors);
  }

  void _verifyCurrentCourse() {
    String? currentCourse = state.currentCourse;
    if (state.currentCourse != null) {
      try {
        final currentConnector = state.vocabConnectorSettings.firstWhere(
          (connector) => connector.path == state.currentCourse,
        );
        if (currentConnector.syncState == SyncState.syncNothing) {
          print('Current course ${currentConnector.path} is not usable.');
          currentCourse = null;
        }
      } catch (e) {
        print('Current course ${state.currentCourse} not found in connectors.');
        currentCourse = null;
      }
    }
    state = state.copyWith(currentCourse: currentCourse);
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
    final connectorSettings = state.vocabConnectorSettingsByPath(course);
    final vocabConnector = connectorSettings?.connector;
    if (vocabConnector == null) {
      print('No connector found for course: $course');
      return;
    }
    if (connectorSettings?.syncState == SyncState.syncNothing) {
      print('Cannot set current course to $course because it is not usable.');
      return;
    }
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
    try {
      return vocabConnectorSettings
          .firstWhere((s) => s.path == currentCourse)
          .connector;
    } catch (e) {
      print('No connector found for path: $currentCourse');
      return null;
    }
  }

  List<VocabConnector> get connectors =>
      vocabConnectorSettings.map((s) => s.connector).toList();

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
      'syncState': syncState.key,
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

enum SyncState {
  syncNothing("sync_nothing"),
  syncDb("sync_db"),
  syncAll("sync_all");

  final String key;
  const SyncState(this.key);

  static SyncState fromString(String value) {
    for (var state in SyncState.values) {
      if (state.key == value) {
        return state;
      }
    }
    return SyncState.syncNothing;
  }

  String displayName() {
    switch (this) {
      case SyncState.syncNothing:
        return 'Not Usable';
      case SyncState.syncDb:
        return 'Usable';
      case SyncState.syncAll:
        return 'Downloaded';
    }
  }
}
