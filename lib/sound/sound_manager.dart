import 'package:sound_effect/sound_effect.dart';

class SoundManager {
  static final SoundManager _instance = SoundManager._internal();

  factory SoundManager() {
    return _instance;
  }

  SoundManager._internal();

  final SoundEffect _player = SoundEffect();

  Future<void> init() async {
    await _player.initialize();
  }

  void playSound(String id) {
    _player.play(id);
  }

  void addSound(String id, String assetPath) {
    _player.load(id, assetPath);
  }
}
