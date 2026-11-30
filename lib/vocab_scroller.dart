import 'package:material_ui/material_ui.dart';

class VocabScroller extends StatefulWidget {
  const VocabScroller({super.key});

  @override
  State<VocabScroller> createState() => _VocabScrollerState();
}

class _VocabScrollerState extends State<VocabScroller> {
  final PageController _pageController = PageController();
  final List<String> _items = List.generate(10, (i) => 'Item $i');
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
    await Future.delayed(const Duration(milliseconds: 300));
    final start = _items.length;
    setState(() {
      _items.addAll(List.generate(10, (i) => 'Item ${start + i}'));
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
    return Scaffold(
      body: PageView.builder(
        controller: _pageController,
        scrollDirection: Axis.vertical,
        itemCount: _items.length,
        onPageChanged: _onPageChanged,
        itemBuilder: (context, index) {
          return Container(
            color: Colors.primaries[index % Colors.primaries.length].shade900,
            alignment: Alignment.center,
            child: Text(
              _items[index],
              style: const TextStyle(color: Colors.white, fontSize: 28),
            ),
          );
        },
      ),
    );
  }
}
