import 'package:audio_session/audio_session.dart';
import 'package:chinese_vocab_scroller/hf/hf_handler.dart';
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

  void playSound(String id) {
    if (!_loadedSounds.containsKey(id)) {
      print('Sound with id $id not found. Make sure to add it first.');
      return;
    }
    _player.play(_loadedSounds[id]!);
  }

  void addSound(String id, String assetPath) async {
    final f = await datasetFile(assetPath);
    print('Loading sound from: ${f.path}');
    print('File exists: ${f.existsSync()}');
    if (!f.existsSync()) {
      print('File does not exist: ${f.path}');
      return;
    }
    print('File size: ${f.lengthSync()} bytes');
    final audioSource = await _player.loadFile(f.path);
    _loadedSounds[id] = audioSource;
  }
}
