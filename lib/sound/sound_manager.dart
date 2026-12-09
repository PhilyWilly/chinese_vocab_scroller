import 'dart:io';

import 'package:audio_session/audio_session.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

class SoundManager {
  static final SoundManager _instance = SoundManager._internal();

  factory SoundManager() {
    return _instance;
  }

  SoundManager._internal();

  late final SoLoud _player;
  final Map<String, AudioSource> _loadedSounds = {};

  Future<void> init() async {
    final session = await AudioSession.instance;
    await session.configure(
      const AudioSessionConfiguration(
        avAudioSessionCategory: AVAudioSessionCategory.playback,
        avAudioSessionCategoryOptions:
            AVAudioSessionCategoryOptions.mixWithOthers,
      ),
    );
    await session.setActive(true);
    _player = SoLoud.instance;
    await _player.init();
  }

  bool playSound(String id) {
    stopAllSounds(); // This is for no duplicate audios
    if (!_loadedSounds.containsKey(id)) {
      print('Sound with id $id not found. Make sure to add it first.');
      return false;
    }
    _player.play(_loadedSounds[id]!);
    return true;
  }

  void addSound(String id, File file) async {
    if (!file.existsSync()) {
      print('File does not exist: ${file.path}');
      return;
    }
    final audioSource = await _player.loadFile(file.path);
    _loadedSounds[id] = audioSource;
  }

  void stopAllSounds() {
    _player.stopAll();
  }
}
