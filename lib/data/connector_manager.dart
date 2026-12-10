import 'dart:convert';

import 'package:vocab_scroller/vocabs/course_config.dart';
import 'package:vocab_scroller/vocabs/metadata_connector.dart';
import 'package:vocab_scroller/vocabs/vocab_connector.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'connector_manager.g.dart';

const courses = 'courses.txt';

const SyncGoal defaultSyncState = SyncGoal.syncNothing;
const Set<int> defaultDifficulty = {1};
SyncState defaultSyncStateData() =>
    SyncState(isSyncing: false, syncedDb: false, syncedAudio: false);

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
    final List<CourseConfig> courseList = await MetadataConnector()
        .getCourseList();
    final List<VocabConnectorSettings> connectors = [];
    final Map<String, SyncGoal> syncGoals = {};
    for (final CourseConfig course in courseList) {
      final String path = course.path;
      final VocabConnectorSettings? existingConnector = state
          .vocabConnectorSettingsByPath(path);
      if (existingConnector != null) {
        await existingConnector.connector.setup();
        syncGoals[path] = existingConnector.syncGoal;
        connectors.add(existingConnector);
        continue;
      }
      final vocabConnector = VocabConnector(path);
      await vocabConnector.setup();
      syncGoals[path] = defaultSyncState;
      connectors.add(
        VocabConnectorSettings(
          path: path,
          difficulty: defaultDifficulty,
          syncGoal: defaultSyncState,
          syncState: defaultSyncStateData(),
          connector: vocabConnector,
          courseName: course.name,
        ),
      );
    }
    state = state.copyWith(vocabConnectorSettings: connectors);
    for (final path in syncGoals.keys) {
      setSyncGoal(path, syncGoals[path]!);
    }
  }

  void _verifyCurrentCourse() {
    String? currentCourse = state.currentCourse;
    if (state.currentCourse != null) {
      try {
        final currentConnector = state.vocabConnectorSettings.firstWhere(
          (connector) => connector.path == state.currentCourse,
        );
        if (currentConnector.syncGoal == SyncGoal.syncNothing) {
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
    state = state.copyWith(currentCourse: course);
    _saveState();
    if (connectorSettings?.syncGoal == SyncGoal.syncNothing) {
      print('Cannot set current course to $course because it is not usable.');
      setSyncGoal(course, SyncGoal.syncDb);
    }
  }

  void setSyncGoal(String course, SyncGoal syncGoal) {
    final connectors = state.vocabConnectorSettings.map((connector) {
      if (connector.path == course) {
        return connector.copyWith(syncGoal: syncGoal);
      }
      return connector;
    }).toList();
    state = state.copyWith(vocabConnectorSettings: connectors);
    if (state.currentCourse == course && syncGoal == SyncGoal.syncNothing) {
      state = state.copyWith(currentCourse: '');
    }
    _saveState();
    final connector = state.vocabConnectorSettingsByPath(course)?.connector;
    if (connector == null) return;
    connector.setSyncGoal(
      syncGoal,
      setSyncState: (syncState) => _setSyncState(course, syncState),
      getSyncState: () =>
          state.vocabConnectorSettingsByPath(course)?.syncState ??
          defaultSyncStateData(),
    );
  }

  void _setSyncState(String course, SyncState syncState) {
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
  final SyncGoal syncGoal;
  final VocabConnector connector;
  final String courseName;

  VocabConnectorSettings({
    required this.path,
    required this.difficulty,
    required this.syncState,
    required this.syncGoal,
    required this.connector,
    required this.courseName,
  });

  VocabConnectorSettings copyWith({
    String? path,
    Set<int>? difficulty,
    SyncGoal? syncGoal,
    SyncState? syncState,
    VocabConnector? connector,
    String? courseName,
  }) {
    return VocabConnectorSettings(
      path: path ?? this.path,
      difficulty: difficulty ?? this.difficulty,
      syncGoal: syncGoal ?? this.syncGoal,
      syncState: syncState ?? this.syncState,
      connector: connector ?? this.connector,
      courseName: courseName ?? this.courseName,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'path': path,
      'difficulty': difficulty.toList(),
      'syncGoal': syncGoal.key,
      'syncState': syncState.toJson(),
      'courseName': courseName,
    };
  }

  factory VocabConnectorSettings.fromJson(Map<String, dynamic> json) {
    return VocabConnectorSettings(
      path: json['path'],
      difficulty: Set<int>.from(json['difficulty']),
      connector: VocabConnector(json['path']),
      syncGoal: SyncGoal.fromString(json['syncGoal']),
      syncState: SyncState.fromJson(json['syncState']),
      courseName: json['courseName'],
    );
  }
}

enum SyncGoal {
  syncNothing("sync_nothing"),
  syncDb("sync_db"),
  syncAll("sync_all");

  final String key;
  const SyncGoal(this.key);

  static SyncGoal fromString(String value) {
    for (var state in SyncGoal.values) {
      if (state.key == value) {
        return state;
      }
    }
    return SyncGoal.syncNothing;
  }

  String displayName() {
    switch (this) {
      case SyncGoal.syncNothing:
        return 'Not Usable';
      case SyncGoal.syncDb:
        return 'Usable';
      case SyncGoal.syncAll:
        return 'Downloaded';
    }
  }
}

class SyncState {
  final bool isSyncing;
  final bool syncedDb;
  final bool syncedAudio;

  const SyncState({
    required this.isSyncing,
    required this.syncedDb,
    required this.syncedAudio,
  });

  SyncState copyWith({bool? isSyncing, bool? syncedDb, bool? syncedAudio}) {
    return SyncState(
      isSyncing: isSyncing ?? this.isSyncing,
      syncedDb: syncedDb ?? this.syncedDb,
      syncedAudio: syncedAudio ?? this.syncedAudio,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'isSyncing': isSyncing,
      'syncedDb': syncedDb,
      'syncedAudio': syncedAudio,
    };
  }

  factory SyncState.fromJson(Map<String, dynamic> json) {
    return SyncState(
      isSyncing: json['isSyncing'] ?? false,
      syncedDb: json['syncedDb'] ?? false,
      syncedAudio: json['syncedAudio'] ?? false,
    );
  }

  @override
  String toString() {
    return 'SyncState(isSyncing: $isSyncing, syncedDb: $syncedDb, syncedAudio: $syncedAudio)';
  }
}
