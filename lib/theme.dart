import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

FThemeData getTheme(BuildContext context) {
  // final brightness = MediaQuery.of(context).platformBrightness;
  final brightness = Brightness.dark;
  final theme = brightness == Brightness.dark
      ? FTheme.neutral.dark.touch
      : FTheme.neutral.light.touch;
  return theme;
}
