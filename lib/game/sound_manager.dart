import 'package:flutter/services.dart';

class SoundManager {
  static const _channel = MethodChannel('tetris_sound');

  void playHardDrop()  => _channel.invokeMethod('hard_drop');
  void playLineClear() => _channel.invokeMethod('line_clear');
  void playGameStart() => _channel.invokeMethod('game_start');
  void playGameOver()  => _channel.invokeMethod('game_over');

  void dispose() {}
}
