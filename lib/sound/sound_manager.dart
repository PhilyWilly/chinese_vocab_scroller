import 'package:flutter_soloud/flutter_soloud.dart';

class SoundManager {
  static final SoundManager _instance = SoundManager._internal();

  factory SoundManager() {
    return _instance;
  }

  SoundManager._internal();

  final SoLoud _player = SoLoud.instance;
  final Map<String, AudioSource> _loadedSounds = {};

  Future<void> init() async {
    await _player.init();
  }

  void playSound(String id) {
    if (!_loadedSounds.containsKey(id)) {
      print('Sound with id $id not found. Make sure to add it first.');
      return;
    }
    _player.play(_loadedSounds[id]!);
  }

  void addSound(String id, String assetPath) async {
    final audioSource = await _player.loadAsset(assetPath);
    _loadedSounds[id] = audioSource;
  }
}
