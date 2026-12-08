import 'package:forui/theme.dart';
import 'package:material_ui/material_ui.dart';

const Color _lightBackground = Color.fromARGB(255, 200, 200, 200);
const Color _darkBackground = Color.fromARGB(255, 41, 41, 41);

class Spoiler extends StatefulWidget {
  final Widget child;
  final bool initiallyRevealed;
  final Color? coverColor;
  final BorderRadius borderRadius;

  const Spoiler({
    super.key,
    required this.child,
    this.initiallyRevealed = false,
    this.coverColor,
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

  Color get _coverColor => context.theme.colors.brightness == Brightness.dark
      ? _darkBackground
      : _lightBackground;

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
                  child: ColoredBox(color: widget.coverColor ?? _coverColor),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
