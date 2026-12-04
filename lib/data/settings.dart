import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'settings.g.dart';

@riverpod
class Settings extends _$Settings {
  @override
  SettingsData build() {
    return SettingsData(difficulties: {1});
  }

  void updateHSKSet(Set<int> newSet) {
    print('Updating HSK Levels to: $newSet');
    state = state.copyWith(difficulties: Set<int>.from(newSet));
  }

  void updateShowPinyin(bool newValue) {
    print('Updating showPinyin to: $newValue');
    state = state.copyWith(showPinyin: newValue);
  }

  void updateHideTranslation(bool newValue) {
    print('Updating hideTranslation to: $newValue');
    state = state.copyWith(hideTranslation: newValue);
  }
}

class SettingsData {
  final Set<int> difficulties; // 1-6 for HSK levels
  final bool showPinyin; // true/false for showing pinyin
  final bool hideTranslation; // true/false for hiding translation

  const SettingsData({
    required this.difficulties,
    this.showPinyin = true,
    this.hideTranslation = true,
  });

  SettingsData copyWith({
    Set<int>? difficulties,
    bool? showPinyin,
    bool? hideTranslation,
  }) {
    return SettingsData(
      difficulties: difficulties ?? this.difficulties,
      showPinyin: showPinyin ?? this.showPinyin,
      hideTranslation: hideTranslation ?? this.hideTranslation,
    );
  }
}
