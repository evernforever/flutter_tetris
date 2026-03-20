// dart run tool/generate_sounds.dart
// assets/sounds/ 폴더에 WAV 파일을 생성하는 스크립트

import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

void main() {
  _write('assets/sounds/line_clear.wav', _buildLineClearWav());
  _write('assets/sounds/hard_drop.wav',  _buildHardDropWav());
  _write('assets/sounds/game_start.wav', _buildGameStartWav());
  _write('assets/sounds/game_over.wav',  _buildGameOverWav());
  print('Done — 4 WAV files written to assets/sounds/');
}

void _write(String path, Uint8List bytes) {
  File(path).writeAsBytesSync(bytes);
  print('  $path (${bytes.length} bytes)');
}

// ── 공통 유틸 ─────────────────────────────────────────────

Uint8List _buildWav(Int16List samples, int sampleRate) {
  const channels = 1;
  const bitsPerSample = 16;
  final dataBytes = samples.buffer.asUint8List();
  final total = 44 + dataBytes.length;
  final buf = ByteData(total);

  void str(int offset, String s) {
    for (int i = 0; i < s.length; i++) buf.setUint8(offset + i, s.codeUnitAt(i));
  }

  str(0, 'RIFF');
  buf.setUint32(4, total - 8, Endian.little);
  str(8, 'WAVE');
  str(12, 'fmt ');
  buf.setUint32(16, 16, Endian.little);
  buf.setUint16(20, 1, Endian.little);
  buf.setUint16(22, channels, Endian.little);
  buf.setUint32(24, sampleRate, Endian.little);
  buf.setUint32(28, sampleRate * channels * bitsPerSample ~/ 8, Endian.little);
  buf.setUint16(32, channels * bitsPerSample ~/ 8, Endian.little);
  buf.setUint16(34, bitsPerSample, Endian.little);
  str(36, 'data');
  buf.setUint32(40, dataBytes.length, Endian.little);

  final result = buf.buffer.asUint8List();
  result.setRange(44, total, dataBytes);
  return result;
}

Int16List _arpeggio(List<double> freqs, List<int> durationsMs, double decayRate, double volume) {
  const sampleRate = 22050;
  final totalSamples = durationsMs.fold(0, (s, d) => s + sampleRate * d ~/ 1000);
  final data = Int16List(totalSamples);
  int offset = 0;
  for (int k = 0; k < freqs.length; k++) {
    final freq = freqs[k];
    final n = sampleRate * durationsMs[k] ~/ 1000;
    for (int i = 0; i < n; i++) {
      final t = i / sampleRate;
      final env = exp(-t * decayRate);
      final s = (sin(2 * pi * freq * t) * 0.7 + sin(4 * pi * freq * t) * 0.3) * env * volume;
      data[offset++] = s.round().clamp(-32768, 32767);
    }
  }
  return data;
}

// ── 사운드 정의 ───────────────────────────────────────────

// C5→E5→G5→C6, 각 70ms
Uint8List _buildLineClearWav() => _buildWav(
    _arpeggio([523.25, 659.25, 783.99, 1046.50], [70, 70, 70, 70], 18, 28000),
    22050);

// C5→G5, 각 35ms
Uint8List _buildHardDropWav() => _buildWav(
    _arpeggio([523.25, 783.99], [35, 35], 25, 28000),
    22050);

// C4→E4→G4→C5, 90+90+90+200ms
Uint8List _buildGameStartWav() => _buildWav(
    _arpeggio([261.63, 329.63, 392.00, 523.25], [90, 90, 90, 200], 10, 24000),
    22050);

// C5→A4→F4→C4 하강, 100+120+140+300ms
Uint8List _buildGameOverWav() {
  const sampleRate = 22050;
  const freqs = [523.25, 440.00, 349.23, 261.63];
  const durations = [100, 120, 140, 300];
  final totalSamples = durations.fold(0, (s, d) => s + sampleRate * d ~/ 1000);
  final data = Int16List(totalSamples);
  int offset = 0;
  for (int k = 0; k < freqs.length; k++) {
    final freq = freqs[k];
    final n = sampleRate * durations[k] ~/ 1000;
    for (int i = 0; i < n; i++) {
      final t = i / sampleRate;
      final env = exp(-t * 7.0);
      final s = (sin(2 * pi * freq * t) * 0.6 + sin(3 * pi * freq * t) * 0.4) * env * 26000;
      data[offset++] = s.round().clamp(-32768, 32767);
    }
  }
  return _buildWav(data, sampleRate);
}
