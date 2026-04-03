import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';
import 'package:audio_session/audio_session.dart';

class AudioService extends GetxService {
  final _player = AudioPlayer();
  AndroidAudioManager? _androidAudioManager;

  Future<AudioService> init() async {
    final session = await AudioSession.instance;
    _androidAudioManager = AndroidAudioManager();
    await session.configure(AudioSessionConfiguration(
      avAudioSessionCategory: AVAudioSessionCategory.playback,
      avAudioSessionCategoryOptions:
          AVAudioSessionCategoryOptions.mixWithOthers,
      androidAudioAttributes: const AndroidAudioAttributes(
        contentType: AndroidAudioContentType.speech,
        usage: AndroidAudioUsage.media,
      ),
      androidAudioFocusGainType:
          AndroidAudioFocusGainType.gainTransientMayDuck,
      androidWillPauseWhenDucked: false,
    ));
    return this;
  }

  Future<void> playWord(String word, {bool us = true}) async {
    final type = us ? 2 : 1;
    final url = 'https://dict.youdao.com/dictvoice?audio=$word&type=$type';
    await _playUrl(url);
  }

  Future<void> playPhrase(String phrase) async {
    final url = 'https://dict.youdao.com/dictvoice?audio=$phrase&type=2';
    await _playUrl(url);
  }

  Future<void> _playUrl(String url) async {
    try {
      await _player.stop();
      await _player.setUrl(url);
      await _player.play();

      // Wait for playback to finish, then abandon audio focus
      // so other apps' volume is restored
      _player.playerStateStream.firstWhere(
        (state) => state.processingState == ProcessingState.completed,
      ).then((_) {
        _androidAudioManager?.abandonAudioFocus();
      }).catchError((_) {});
    } catch (_) {}
  }

  @override
  void onClose() {
    _player.dispose();
    super.onClose();
  }
}
