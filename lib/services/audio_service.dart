import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:record/record.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';

class AudioService {
  final _recorder = AudioRecorder();
  final _player = AudioPlayer();
  Timer? _timer;

  Future<bool> hasPermission() => _recorder.hasPermission();

  Future<void> startRecording(void Function(Duration) onTick) async {
    String path = '';
    if (!kIsWeb) {
      final dir = await getTemporaryDirectory();
      path = '${dir.path}/rec_${DateTime.now().millisecondsSinceEpoch}.m4a';
    }

    await _recorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc),
      path: path,
    );

    Duration elapsed = Duration.zero;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      elapsed += const Duration(seconds: 1);
      onTick(elapsed);
    });
  }

  Future<String?> stopRecording() async {
    _timer?.cancel();
    return _recorder.stop();
  }

  Future<void> play(String path) async {
    final Source source = (kIsWeb || path.startsWith('blob:'))
        ? UrlSource(path)
        : DeviceFileSource(path);
    await _player.play(source);
  }

  Future<void> stopPlayback() => _player.stop();

  void dispose() {
    _recorder.dispose();
    _player.dispose();
    _timer?.cancel();
  }
}
