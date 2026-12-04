import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'settings.g.dart';

@Riverpod(keepAlive: true)
SharedPreferences sharedPreferences(Ref ref) =>
    throw UnimplementedError('Override in main()');

@Riverpod(keepAlive: true)
class Settings extends _$Settings {
  static const _kDifficulties = 'settings.difficulties';
  static const _kShowPinyin = 'settings.showPinyin';
  static const _kHideTranslation = 'settings.hideTranslation';

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  SettingsData build() {
    final stored = _prefs.getStringList(_kDifficulties);
    return SettingsData(
      difficulties: stored?.map(int.parse).toSet() ?? {1},
      showPinyin: _prefs.getBool(_kShowPinyin) ?? true,
      hideTranslation: _prefs.getBool(_kHideTranslation) ?? true,
    );
  }

  void updateHSKSet(Set<int> newSet) {
    print('Updating HSK Levels to: $newSet');
    state = state.copyWith(difficulties: Set<int>.from(newSet));
    _prefs.setStringList(
      _kDifficulties,
      newSet.map((e) => e.toString()).toList(),
    );
  }

  void updateShowPinyin(bool newValue) {
    print('Updating showPinyin to: $newValue');
    state = state.copyWith(showPinyin: newValue);
    _prefs.setBool(_kShowPinyin, newValue);
  }

  void updateHideTranslation(bool newValue) {
    print('Updating hideTranslation to: $newValue');
    state = state.copyWith(hideTranslation: newValue);
    _prefs.setBool(_kHideTranslation, newValue);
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
