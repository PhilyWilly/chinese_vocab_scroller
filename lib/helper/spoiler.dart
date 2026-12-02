import 'package:material_ui/material_ui.dart';

class Spoiler extends StatefulWidget {
  final Widget child;
  final bool initiallyRevealed;
  final Color coverColor;
  final BorderRadius borderRadius;

  const Spoiler({
    super.key,
    required this.child,
    this.initiallyRevealed = false,
    this.coverColor = const Color(0xFF2B2D31),
    this.borderRadius = const BorderRadius.all(Radius.circular(4)),
  });

  @override
  State<Spoiler> createState() => _SpoilerState();
}

class _SpoilerState extends State<Spoiler> {
  late bool _revealed;

  @override
  void initState() {
    super.initState();
    _revealed = widget.initiallyRevealed;
  }

  void _toggle() {
    setState(() {
      _revealed = !_revealed;
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _toggle,
      behavior: HitTestBehavior.opaque,
      child: ClipRRect(
        borderRadius: widget.borderRadius,
        child: Stack(
          children: [
            widget.child,
            Positioned.fill(
              child: IgnorePointer(
                ignoring: _revealed,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 120),
                  opacity: _revealed ? 0.0 : 1.0,
                  child: ColoredBox(color: widget.coverColor),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
