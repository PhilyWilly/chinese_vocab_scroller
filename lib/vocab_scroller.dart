import 'package:chinese_vocab_scroller/data/map_data.dart';
import 'package:chinese_vocab_scroller/vocab_tile.dart';
import 'package:material_ui/material_ui.dart';

class VocabScroller extends StatefulWidget {
  const VocabScroller({super.key});

  @override
  State<VocabScroller> createState() => _VocabScrollerState();
}

List<String> randomVocabIds(Set<int> hskLevels, int count) {
  final List<String> allIds = [];
  for (final level in hskLevels) {
    final ids = MapData.hskLevelMap[level] ?? [];
    allIds.addAll(ids);
  }
  allIds.shuffle();
  return allIds.take(count).toList();
}

class _VocabScrollerState extends State<VocabScroller> {
  final PageController _pageController = PageController();
  final List<String> _items = randomVocabIds({1}, 10);
  bool _isFetchingMore = false;

  void _onPageChanged(int index) {
    // 1. Preload ahead (e.g., initialize video/media for index + 1 and index + 2)
    _preloadAround(index);

    // 2. Fetch next page from backend when within 3 items of the end
    if (!_isFetchingMore && index >= _items.length - 3) {
      _loadMoreItems();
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

  Future<void> _loadMoreItems() async {
    setState(() => _isFetchingMore = true);
    setState(() {
      _items.addAll(randomVocabIds({1}, 10));
      _isFetchingMore = false;
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PageView.builder(
      controller: _pageController,
      scrollDirection: Axis.vertical,
      itemCount: _items.length,
      onPageChanged: _onPageChanged,
      itemBuilder: (context, index) {
        return VocabTile(id: _items[index]);
      },
    );
  }
}
