import 'dart:io';

import 'package:forui/forui.dart';
import 'package:vocab_scroller/sound/sound_manager.dart';
import 'package:vocab_scroller/vocabs/course_config.dart';
import 'package:vocab_scroller/vocabs/metadata_connector.dart';
import 'package:vocab_scroller/vocabs/vocab_connector.dart';
import 'package:vocab_scroller/vocab_tile.dart';
import 'package:vocab_scroller/vocabs/sqlite3_connector.dart';
import 'package:vocab_scroller/data/connector_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class VocabScroller extends ConsumerStatefulWidget {
  const VocabScroller({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _VocabScrollerState();
}

const int preloadThreshold =
    3; // Number of items from the end to trigger loading more
const int itemsToLoad = 3; // Number of items to load each time

class _VocabScrollerState extends ConsumerState<VocabScroller> {
  final PageController _pageController = PageController();
  final List<String> _items = [];
  bool _isFetchingMore = false;
  VocabConnector? get _vocabConnector =>
      ref.watch(connectorManagerProvider).currentVocabConnector;
  Sqlite3Connector? get _sqliteConnector => _vocabConnector != null
      ? Sqlite3Connector(_vocabConnector!.dbFilePath)
      : null;

  Set<int> _currentDifficultyLevels = {}; // Store the current Difficulty levels

  void _onPageChanged(int index, Set<int> difficultyLevels) {
    // 1. Preload ahead (e.g., initialize video/media for index + 1 and index + 2)
    _preloadAround(index);

    // 2. Fetch next page from backend when within 3 items of the end
    if (!_isFetchingMore && index >= _items.length - preloadThreshold) {
      _loadMoreItems(difficultyLevels);
    }
  }

  void _preloadAround(int currentIndex) {
    final targets = [currentIndex + 1, currentIndex + 2];
    for (final i in targets) {
      if (i >= 0 && i < _items.length) {
        // Trigger your media/video controller initialization or cache warm-up here
      }
    }
  }

  void _loadMoreItems(Set<int> difficultyLevels) async {
    setState(() => _isFetchingMore = true);
    final addingItems = randomVocabIds(difficultyLevels, itemsToLoad);
    setState(() {
      _items.addAll(addingItems);
      _isFetchingMore = false;
    });
    for (final id in addingItems) {
      try {
        await _getAudioFileForId(id);
      } catch (e) {
        print('Error fetching audio for id $id: $e');
      }
    }
  }

  Future<void> _getAudioFileForId(String id) async {
    final String? audioFileName = _sqliteConnector?.getAudioPath(int.parse(id));
    if (audioFileName == null) return;
    final String audioFilePath = audioFileName;
    final File? audioFile = await _vocabConnector?.getAudioFile(audioFilePath);
    if (audioFile == null) return;
    if (!audioFile.existsSync()) return;
    SoundManager().addSound(audioFileName, audioFile);
  }

  List<String> randomVocabIds(Set<int> difficultyLevels, int count) {
    final ids = _sqliteConnector!.getDifficultyIds(difficultyLevels);
    ids.shuffle();
    return ids.take(count).map((id) => id.toString()).toList();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = ref.watch(connectorManagerProvider);

    final currentConnector = provider.currentVocabConnector;
    if (currentConnector == null) {
      return _SelectCourse();
    }

    final currenctConnectorSettings = provider.vocabConnectorSettingsByPath(
      currentConnector.vocabPath,
    );

    if (currenctConnectorSettings?.syncState.syncedDb != true) {
      if (currenctConnectorSettings?.syncState.isSyncing == true) {
        return const Center(
          child: IntrinsicHeight(
            child: Column(
              children: [
                Text('Syncing database... Please wait.'),
                SizedBox(height: 16),
                FCircularProgress(),
              ],
            ),
          ),
        );
      }
      return Center(
        child: SizedBox(
          width: 200,
          child: IntrinsicHeight(
            child: Column(
              children: [
                Text(
                  'Database for course ${currentConnector.vocabPath} is not synced. Please connect to the internet and try again.',
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 16),
                FButton.icon(
                  onPress: () {
                    ref
                        .read(connectorManagerProvider.notifier)
                        .setSyncGoal(
                          currentConnector.vocabPath,
                          SyncGoal.syncDb,
                        );
                  },
                  child: const Icon(Icons.sync),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_sqliteConnector == null || !_sqliteConnector!.dbFileExists) {
      return Center(
        child: SizedBox(
          width: 200,
          child: Text(
            'Database file not found for course: ${currentConnector.vocabPath}. Please check your settings.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final difficultyLevels = currenctConnectorSettings!
        .difficulty; // Rebuild when difficulty levels change

    if (_currentDifficultyLevels != difficultyLevels) {
      _currentDifficultyLevels = difficultyLevels;
      _items.clear(); // Clear existing items if difficulty levels change
    }

    if (_items.isEmpty) {
      _loadMoreItems(difficultyLevels);
      _loadMoreItems(difficultyLevels);
      if (_pageController.hasClients) {
        _pageController.jumpToPage(
          0,
        ); // Reset to the first page when items are reloaded
      }
    }

    return PageView.builder(
      controller: _pageController,
      scrollDirection: Axis.vertical,
      itemCount: _items.length,
      onPageChanged: (index) => _onPageChanged(index, difficultyLevels),
      itemBuilder: (context, index) {
        return VocabTile(id: _items[index]);
      },
    );
  }
}

class _SelectCourse extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connectors = ref.watch(connectorManagerProvider);
    return FutureBuilder(
      future: MetadataConnector().getCourseList(),
      builder: (context, asyncSnapshot) {
        final List<CourseConfig> courses = asyncSnapshot.data ?? [];
        return Column(
          children: [
            SizedBox(height: 32.0),
            Text(
              'Select a course to start:',
              style: const TextStyle(
                fontSize: 28.0,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 64.0),
            SingleChildScrollView(
              child: Wrap(
                spacing: 16.0,
                runSpacing: 16.0,
                children: connectors.vocabConnectorSettings.map((settings) {
                  late final CourseConfig? courseConfig;
                  try {
                    courseConfig = courses.firstWhere(
                      (course) => course.name == settings.courseName,
                    );
                  } catch (e) {
                    print(
                      'Course config not found for ${settings.courseName}: $e',
                    );
                    courseConfig = null;
                  }
                  return _CourseWidget(
                    settings: settings,
                    courseConfig: courseConfig,
                    onTap: () {
                      ref
                          .read(connectorManagerProvider.notifier)
                          .setCurrentCourse(settings.path);
                    },
                  );
                }).toList(),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CourseWidget extends StatelessWidget {
  const new({
    required this.settings,
    required this.courseConfig,
    required this.onTap,
  });

  final VocabConnectorSettings settings;
  final CourseConfig? courseConfig;
  final VoidCallback onTap;
  final double size = 160.0;

  @override
  Widget build(BuildContext context) {
    print(
      'Language icon for ${settings.courseName}: ${courseConfig?.languageIcon}',
    );
    return GestureDetector(
      onTap: () {
        onTap();
      },
      child: SizedBox(
        width: size,
        height: size,
        child: FCard(
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  settings.courseName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (courseConfig != null)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Text(courseConfig!.languageIcon),
                      Icon(Icons.arrow_forward, size: 16),
                      Text(courseConfig!.translatedLanguageIcon),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
