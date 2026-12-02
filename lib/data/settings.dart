import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'settings.g.dart';

@riverpod
class Settings extends _$Settings {
  @override
  SettingsData build() {
    return SettingsData(hskLevel: {1}, theme: '');
  }

  void updateHSKSet(Set<int> newSet) {
    print('Updating HSK Levels to: $newSet');
    state = state.copyWith(hskLevel: Set<int>.from(newSet));
  }

  void updateTheme(String newTheme) {
    state = state.copyWith(theme: newTheme);
  }
}

class SettingsData {
  final Set<int> hskLevel; // 1-6 for HSK levels, 0 for other
  final String? theme;

  const SettingsData({required this.hskLevel, required this.theme});

  SettingsData copyWith({Set<int>? hskLevel, String? theme}) {
    return SettingsData(
      hskLevel: hskLevel ?? this.hskLevel,
      theme: theme ?? this.theme,
    );
  }
}
