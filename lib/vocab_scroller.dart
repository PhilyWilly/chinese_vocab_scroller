import 'package:chinese_vocab_scroller/data/map_data.dart';
import 'package:chinese_vocab_scroller/data/settings.dart';
import 'package:chinese_vocab_scroller/sound/sound_manager.dart';
import 'package:chinese_vocab_scroller/vocab_tile.dart';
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

  void _onPageChanged(int index, Set<int> hskLevels) {
    // 1. Preload ahead (e.g., initialize video/media for index + 1 and index + 2)
    _preloadAround(index);

    // 2. Fetch next page from backend when within 3 items of the end
    if (!_isFetchingMore && index >= _items.length - preloadThreshold) {
      _loadMoreItems(hskLevels);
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

  Future<void> _loadMoreItems(Set<int> hskLevels) async {
    print('Loading more items for HSK Levels: $hskLevels');
    setState(() => _isFetchingMore = true);
    final addingItems = await randomVocabIds(hskLevels, itemsToLoad);
    setState(() {
      _items.addAll(addingItems);
      _isFetchingMore = false;
    });
  }

  @override
  void initState() {
    super.initState();
    _loadMoreItems(ref.read(settingsProvider).hskLevel); // Initial load
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hskLevels = ref
        .watch(settingsProvider)
        .hskLevel; // Rebuild when HSK levels change
    return PageView.builder(
      controller: _pageController,
      scrollDirection: Axis.vertical,
      itemCount: _items.length,
      onPageChanged: (index) => _onPageChanged(index, hskLevels),
      itemBuilder: (context, index) {
        return VocabTile(id: _items[index]);
      },
    );
  }
}

Future<List<String>> randomVocabIds(Set<int> hskLevels, int count) async {
  final List<String> allIds = [];
  for (final level in hskLevels) {
    final ids = MapData.hskLevelMap[level] ?? [];
    allIds.addAll(ids);
  }
  allIds.shuffle();
  final List<String> result = allIds.take(count).toList();
  for (final id in result) {
    final vocabData = await VocabTileData.fromIdMap(id);
    if (vocabData == null) {
      print('No vocab data found for id: $id');
      continue;
    }
    final String? normalSound = vocabData.audioNormal;
    final String? slowedSound = vocabData.audioSlow;
    if (normalSound != null) {
      SoundManager().addSound(normalSound, normalSound);
    }
    if (slowedSound != null) {
      SoundManager().addSound(slowedSound, slowedSound);
    }
  }
  return result;
}
