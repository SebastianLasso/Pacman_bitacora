import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

/// Administrador de efectos de sonido retro (8-bit) sintetizados en memoria.
/// No requiere archivos externos y funciona offline en Android (APK) y desktop.
class SoundManager {
  SoundManager._();

  static final SoundManager instance = SoundManager._();

  bool muted = false;
  bool musicEnabled = true;
  bool _musicPlaying = false;
  bool _chompToggle = false;
  DateTime _lastChompTime = DateTime.fromMillisecondsSinceEpoch(0);

  AudioPlayer? _chompPlayer;
  AudioPlayer? _sfxPlayer;
  AudioPlayer? _musicPlayer;

  late final Uint8List _chompA = _buildSweepWav(
    startHz: 260,
    endHz: 460,
    durationMs: 75,
    volume: 0.28,
    squareWave: false,
  );

  late final Uint8List _chompB = _buildSweepWav(
    startHz: 440,
    endHz: 240,
    durationMs: 75,
    volume: 0.28,
    squareWave: false,
  );

  late final Uint8List _powerWav = _buildMelodyWav(
    notesHz: [440, 554, 659, 880],
    noteMs: 65,
    volume: 0.34,
  );

  late final Uint8List _eatGhostWav = _buildSweepWav(
    startHz: 320,
    endHz: 1150,
    durationMs: 220,
    volume: 0.38,
    squareWave: true,
  );

  late final Uint8List _deathWav = _buildMelodyWav(
    notesHz: [620, 560, 500, 440, 380, 310, 240, 170],
    noteMs: 95,
    volume: 0.38,
  );

  late final Uint8List _levelCompleteWav = _buildMelodyWav(
    notesHz: [523, 659, 784, 1047, 784, 1047],
    noteMs: 95,
    volume: 0.36,
  );

  late final Uint8List _correctAnswerWav = _buildMelodyWav(
    notesHz: [523, 659, 784, 1047],
    noteMs: 70,
    volume: 0.35,
  );

  late final Uint8List _wrongAnswerWav = _buildMelodyWav(
    notesHz: [310, 245],
    noteMs: 115,
    volume: 0.30,
  );

  late final Uint8List _countdownTickWav = _buildSweepWav(
    startHz: 520,
    endHz: 520,
    durationMs: 65,
    volume: 0.24,
    squareWave: false,
  );

  late final Uint8List _countdownGoWav = _buildSweepWav(
    startHz: 780,
    endHz: 1040,
    durationMs: 130,
    volume: 0.32,
    squareWave: false,
  );

  late final Uint8List _teleportWav = _buildSweepWav(
    startHz: 320,
    endHz: 1020,
    durationMs: 140,
    volume: 0.28,
    squareWave: false,
  );

  late final Uint8List _ghostShotWav = _buildSweepWav(
    startHz: 740,
    endHz: 240,
    durationMs: 105,
    volume: 0.24,
    squareWave: true,
  );

  late final Uint8List _achievementWav = _buildMelodyWav(
    notesHz: [659, 880, 1175, 1319],
    noteMs: 75,
    volume: 0.34,
  );

  late final Uint8List _superPowerWav = _buildMelodyWav(
    notesHz: [523, 659, 784, 1047, 1319, 1568],
    noteMs: 65,
    volume: 0.40,
  );

  late final Uint8List _missionCompleteWav = _buildMelodyWav(
    notesHz: [587, 740, 880, 1175],
    noteMs: 75,
    volume: 0.36,
  );

  late final Uint8List _rewardUnlockWav = _buildMelodyWav(
    notesHz: [523, 659, 784, 1047, 1319],
    noteMs: 80,
    volume: 0.38,
  );

  /// Melodía retro navideña 8-bit sintetizada en memoria (sin archivos externos).
  late final Uint8List _christmasMusicLoopWav = _buildChristmasChiptuneWav();

  void toggleMuted() {
    muted = !muted;
    if (muted) {
      unawaited(_stopSfx());
    }
  }

  void setMusicEnabled(bool enabled) {
    musicEnabled = enabled;
    if (!enabled) {
      stopBackgroundMusic();
    }
  }

  void toggleMusic() {
    setMusicEnabled(!musicEnabled);
    if (musicEnabled) {
      startBackgroundMusic();
    }
  }

  void startBackgroundMusic() {
    if (!musicEnabled || _musicPlaying) return;
    _musicPlaying = true;
    unawaited(() async {
      try {
        final player = _musicPlayer ??=
            AudioPlayer()..setReleaseMode(ReleaseMode.loop);
        await player.stop();
        await player.play(
          BytesSource(_christmasMusicLoopWav, mimeType: 'audio/wav'),
        );
      } catch (_) {
        _musicPlaying = false;
      }
    }());
  }

  void stopBackgroundMusic() {
    _musicPlaying = false;
    unawaited(() async {
      try {
        await _musicPlayer?.stop();
      } catch (_) {}
    }());
  }

  Future<void> _stopSfx() async {
    try {
      await _chompPlayer?.stop();
      await _sfxPlayer?.stop();
    } catch (_) {
      // Ignoramos errores de plataforma (por ejemplo en tests sin plugin).
    }
  }

  AudioPlayer _getChompPlayer() {
    return _chompPlayer ??= AudioPlayer()..setReleaseMode(ReleaseMode.stop);
  }

  AudioPlayer _getSfxPlayer() {
    return _sfxPlayer ??= AudioPlayer()..setReleaseMode(ReleaseMode.stop);
  }

  void _play(Uint8List wavBytes, {required bool isChomp}) {
    if (muted) return;
    unawaited(() async {
      try {
        final player = isChomp ? _getChompPlayer() : _getSfxPlayer();
        await player.stop();
        await player.play(BytesSource(wavBytes, mimeType: 'audio/wav'));
      } catch (_) {
        // En entorno de pruebas unitarias/widget no hay canal nativo de audio.
      }
    }());
  }

  void playChomp() {
    if (muted) return;
    final now = DateTime.now();
    // Evita saturar el canal de audio si Pac-Man come muy rápido.
    if (now.difference(_lastChompTime).inMilliseconds < 85) return;
    _lastChompTime = now;
    _chompToggle = !_chompToggle;
    _play(_chompToggle ? _chompA : _chompB, isChomp: true);
  }

  void playPower() => _play(_powerWav, isChomp: false);

  void playEatGhost() => _play(_eatGhostWav, isChomp: false);

  void playDeath() => _play(_deathWav, isChomp: false);

  void playLevelComplete() => _play(_levelCompleteWav, isChomp: false);

  void playCorrectAnswer() => _play(_correctAnswerWav, isChomp: false);

  void playWrongAnswer() => _play(_wrongAnswerWav, isChomp: false);

  void playCountdownTick() => _play(_countdownTickWav, isChomp: false);

  void playCountdownGo() => _play(_countdownGoWav, isChomp: false);

  void playTeleport() => _play(_teleportWav, isChomp: false);

  void playGhostShot() => _play(_ghostShotWav, isChomp: false);

  void playAchievement() => _play(_achievementWav, isChomp: false);

  void playSuperPower() => _play(_superPowerWav, isChomp: false);

  void playMissionComplete() => _play(_missionCompleteWav, isChomp: false);

  void playRewardUnlock() => _play(_rewardUnlockWav, isChomp: false);

  // -------------------------------------------------------------------
  // Generador PCM WAV (16-bit mono, 22050 Hz)
  // -------------------------------------------------------------------

  static const int _sampleRate = 22050;

  static Uint8List _buildSweepWav({
    required double startHz,
    required double endHz,
    required int durationMs,
    required double volume,
    required bool squareWave,
  }) {
    final sampleCount = (_sampleRate * durationMs / 1000).round();
    final samples = Int16List(sampleCount);
    double phase = 0.0;

    for (int i = 0; i < sampleCount; i++) {
      final t = i / sampleCount;
      final freq = startHz + (endHz - startHz) * t;
      phase += 2 * pi * freq / _sampleRate;

      // Envolvente suave para evitar clics al inicio y final.
      final env = _envelope(t);
      final raw = squareWave ? (sin(phase) >= 0 ? 1.0 : -1.0) : sin(phase);
      samples[i] = (raw * volume * env * 32767).round().clamp(-32768, 32767);
    }
    return _encodeWav(samples);
  }

  static Uint8List _buildMelodyWav({
    required List<double> notesHz,
    required int noteMs,
    required double volume,
  }) {
    final samplesPerNote = (_sampleRate * noteMs / 1000).round();
    final totalSamples = samplesPerNote * notesHz.length;
    final samples = Int16List(totalSamples);

    for (int n = 0; n < notesHz.length; n++) {
      final freq = notesHz[n];
      double phase = 0.0;
      final offset = n * samplesPerNote;
      for (int i = 0; i < samplesPerNote; i++) {
        final t = i / samplesPerNote;
        phase += 2 * pi * freq / _sampleRate;
        final env = _envelope(t);
        // Mezcla suave de onda triangular/senoidal con toque retro.
        final wave = 0.7 * sin(phase) + 0.3 * (sin(phase) >= 0 ? 1.0 : -1.0);
        samples[offset + i] = (wave * volume * env * 32767)
            .round()
            .clamp(-32768, 32767);
      }
    }
    return _encodeWav(samples);
  }

  /// Melodía chiptune navideña 8-bit alegre (Jingle Bells retro con bajo suave).
  static Uint8List _buildChristmasChiptuneWav() {
    // 0 = silencio; frecuencias en Hz (escala de Do mayor).
    const e5 = 659.25;
    const g5 = 783.99;
    const c5 = 523.25;
    const d5 = 587.33;
    const f5 = 698.46;
    const c3 = 130.81;
    const f3 = 174.61;
    const g3 = 196.00;

    const melody = <double>[
      e5, e5, e5, 0, e5, e5, e5, 0,
      e5, g5, c5, d5, e5, 0, 0, 0,
      f5, f5, f5, f5, f5, e5, e5, e5,
      e5, d5, d5, e5, d5, 0, g5, 0,
    ];
    const bass = <double>[
      c3, 0, g3, 0, c3, 0, g3, 0,
      c3, 0, g3, 0, c3, 0, g3, 0,
      f3, 0, c3, 0, c3, 0, g3, 0,
      g3, 0, g3, 0, g3, 0, g3, 0,
    ];

    const stepMs = 195;
    final samplesPerStep = (_sampleRate * stepMs / 1000).round();
    final totalSamples = samplesPerStep * melody.length;
    final samples = Int16List(totalSamples);

    for (int step = 0; step < melody.length; step++) {
      final leadHz = melody[step];
      final bassHz = bass[step];
      double leadPhase = 0;
      double bassPhase = 0;
      final offset = step * samplesPerStep;

      for (int i = 0; i < samplesPerStep; i++) {
        final t = i / samplesPerStep;
        final env = _envelope(t);
        double sample = 0;

        if (leadHz > 0) {
          leadPhase += 2 * pi * leadHz / _sampleRate;
          // Onda chiptune suave (mezcla seno + cuadrada)
          final sq = sin(leadPhase) >= 0 ? 1.0 : -1.0;
          sample += (0.68 * sin(leadPhase) + 0.32 * sq) * 0.11 * env;
        }
        if (bassHz > 0) {
          bassPhase += 2 * pi * bassHz / _sampleRate;
          sample += sin(bassPhase) * 0.065 * env;
        }

        samples[offset + i] = (sample * 32767).round().clamp(-32768, 32767);
      }
    }

    return _encodeWav(samples);
  }

  static double _envelope(double t) {
    if (t < 0.08) return t / 0.08;
    if (t > 0.85) return (1.0 - t) / 0.15;
    return 1.0;
  }

  static Uint8List _encodeWav(Int16List samples) {
    final dataSize = samples.length * 2;
    final buffer = ByteData(44 + dataSize);

    void writeAscii(int offset, String text) {
      for (int i = 0; i < text.length; i++) {
        buffer.setUint8(offset + i, text.codeUnitAt(i));
      }
    }

    writeAscii(0, 'RIFF');
    buffer.setUint32(4, 36 + dataSize, Endian.little);
    writeAscii(8, 'WAVE');
    writeAscii(12, 'fmt ');
    buffer.setUint32(16, 16, Endian.little); // PCM chunk size
    buffer.setUint16(20, 1, Endian.little); // PCM format
    buffer.setUint16(22, 1, Endian.little); // Mono
    buffer.setUint32(24, _sampleRate, Endian.little);
    buffer.setUint32(28, _sampleRate * 2, Endian.little); // Byte rate
    buffer.setUint16(32, 2, Endian.little); // Block align
    buffer.setUint16(34, 16, Endian.little); // Bits per sample
    writeAscii(36, 'data');
    buffer.setUint32(40, dataSize, Endian.little);

    for (int i = 0; i < samples.length; i++) {
      buffer.setInt16(44 + i * 2, samples[i], Endian.little);
    }

    return buffer.buffer.asUint8List();
  }
}
