import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'settings.g.dart';

const bool defaultShowPinyin = true;
const bool defaultHideTranslation = true;
const bool defaultAutoPlayAudio = true;

@Riverpod(keepAlive: true)
SharedPreferences sharedSettings(Ref ref) =>
    throw UnimplementedError('Overridep in main()');

@Riverpod(keepAlive: true)
class Settings extends _$Settings {
  static const _kShowPinyin = 'settings.showPinyin';
  static const _kHideTranslation = 'settings.hideTranslation';
  static const _kAutoPlayAudio = 'settings.autoPlayAudio';

  SharedPreferences get _prefs => ref.read(sharedSettingsProvider);

  @override
  SettingsData build() {
    final settings = SettingsData(
      showPinyin: _prefs.getBool(_kShowPinyin) ?? defaultShowPinyin,
      hideTranslation:
          _prefs.getBool(_kHideTranslation) ?? defaultHideTranslation,
      autoPlayAudio: _prefs.getBool(_kAutoPlayAudio) ?? defaultAutoPlayAudio,
    );
    return settings;
  }

  void updateShowPinyin(bool newValue) {
    state = state.copyWith(showPinyin: newValue);
    _prefs.setBool(_kShowPinyin, newValue);
  }

  void updateHideTranslation(bool newValue) {
    state = state.copyWith(hideTranslation: newValue);
    _prefs.setBool(_kHideTranslation, newValue);
  }

  void updateAutoPlayAudio(bool newValue) {
    state = state.copyWith(autoPlayAudio: newValue);
    _prefs.setBool(_kAutoPlayAudio, newValue);
  }
}

class SettingsData {
  final bool showPinyin; // true/false for showing pinyin
  final bool hideTranslation; // true/false for hiding translation
  final bool autoPlayAudio; // true/false for auto-playing audio

  const SettingsData({
    this.showPinyin = defaultShowPinyin,
    this.hideTranslation = defaultHideTranslation,
    this.autoPlayAudio = defaultAutoPlayAudio,
  });

  SettingsData copyWith({
    bool? showPinyin,
    bool? hideTranslation,
    bool? autoPlayAudio,
  }) {
    return SettingsData(
      showPinyin: showPinyin ?? this.showPinyin,
      hideTranslation: hideTranslation ?? this.hideTranslation,
      autoPlayAudio: autoPlayAudio ?? this.autoPlayAudio,
    );
  }
}
