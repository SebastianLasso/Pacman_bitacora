import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

/// Selección de canciones navideñas de fondo (8-bit con cascabeles).
enum ChristmasMusicMode {
  mix(
    label: 'Mix Navideño',
    shortLabel: 'Mix 🎄',
    description: 'Rota Cascabeles, Feliz Navidad y Villancicos sin repetir',
  ),
  jingleBells(
    label: 'Cascabeles',
    shortLabel: 'Cascabeles',
    description: 'Jingle Bells completo (coro + verso) con cascabeles',
  ),
  merryChristmas(
    label: '¡Feliz Navidad!',
    shortLabel: 'Feliz Nav.',
    description: 'We Wish You a Merry Christmas estilo caja musical',
  ),
  festiveCarols(
    label: 'Villancicos',
    shortLabel: 'Villancicos',
    description: 'Deck the Halls + ¡Al Mundo Paz! con cascabeles',
  );

  final String label;
  final String shortLabel;
  final String description;

  const ChristmasMusicMode({
    required this.label,
    required this.shortLabel,
    required this.description,
  });
}

class _MusicNote {
  final double lead;
  final double harm;
  final double bass;
  final int beats; // en corcheas
  final double bell; // 0.0 = sin cascabel, 0.55 = suave, 1.0 = fuerte

  const _MusicNote(
    this.lead, {
    this.harm = 0,
    this.bass = 0,
    this.beats = 2,
    this.bell = 0,
  });
}

/// Administrador de efectos de sonido retro (8-bit) sintetizados en memoria.
/// No requiere archivos externos y funciona offline en Android (APK) y desktop.
class SoundManager {
  SoundManager._();

  static final SoundManager instance = SoundManager._();

  bool muted = false;
  bool musicEnabled = true;
  ChristmasMusicMode musicMode = ChristmasMusicMode.mix;
  int _mixTrackIndex = 0;
  bool _musicPlaying = false;
  bool _chompToggle = false;
  DateTime _lastChompTime = DateTime.fromMillisecondsSinceEpoch(0);

  AudioPlayer? _chompPlayer;
  AudioPlayer? _sfxPlayer;
  AudioPlayer? _musicPlayer;
  AudioPlayer? _previewPlayer;
  StreamSubscription<void>? _musicCompleteSub;
  final Map<int, Uint8List> _cachedMusicTracks = {};
  final Map<int, Uint8List> _cachedPreviewClips = {};

  static const List<String> _trackTitles = [
    'Cascabeles',
    '¡Feliz Navidad!',
    'Deck the Halls & Al Mundo Paz',
  ];

  String get currentTrackTitle => _trackTitles[_activeTrackIndex];

  int get _activeTrackIndex {
    switch (musicMode) {
      case ChristmasMusicMode.mix:
        return _mixTrackIndex % _trackTitles.length;
      case ChristmasMusicMode.jingleBells:
        return 0;
      case ChristmasMusicMode.merryChristmas:
        return 1;
      case ChristmasMusicMode.festiveCarols:
        return 2;
    }
  }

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

  /// Sonido cristalino brillante al recoger el Regalo de Hielo (❄️).
  late final Uint8List _freezeGiftWav = _buildMelodyWav(
    notesHz: [1319, 1047, 1568, 2093],
    noteMs: 65,
    volume: 0.34,
  );

  /// Acorde mágico protector al recoger el Regalo de Escudo Navideño (🛡️).
  late final Uint8List _shieldGiftWav = _buildMelodyWav(
    notesHz: [392, 523, 659, 784, 1047],
    noteMs: 65,
    volume: 0.36,
  );

  Uint8List _getMusicTrackBytes(int trackIndex) {
    final normalized = trackIndex % _trackTitles.length;
    return _cachedMusicTracks.putIfAbsent(normalized, () {
      switch (normalized) {
        case 0:
          return _buildJingleBellsWav();
        case 1:
          return _buildMerryChristmasWav();
        default:
          return _buildFestiveCarolsWav();
      }
    });
  }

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

  void setMusicMode(ChristmasMusicMode mode) {
    final changed = musicMode != mode;
    musicMode = mode;
    if (mode == ChristmasMusicMode.mix) {
      _mixTrackIndex = 0;
    }
    if (changed && _musicPlaying && musicEnabled) {
      _playActiveMusicTrack();
    }
  }

  /// Avanza a la siguiente canción navideña cuando el modo Mix está activo
  /// (por ejemplo al terminar una pista o al avanzar de nivel).
  void advanceMixTrack() {
    if (musicMode != ChristmasMusicMode.mix) return;
    _mixTrackIndex = (_mixTrackIndex + 1) % _trackTitles.length;
    if (_musicPlaying && musicEnabled) {
      _playActiveMusicTrack();
    }
  }

  /// Avanza manualmente a la siguiente canción navideña desde Pausa (en modo
  /// Mix o canción fija) y reproduce una muestra corta si está en pausa.
  void nextTrack({bool previewIfPaused = false}) {
    switch (musicMode) {
      case ChristmasMusicMode.mix:
        _mixTrackIndex = (_mixTrackIndex + 1) % _trackTitles.length;
        break;
      case ChristmasMusicMode.jingleBells:
        musicMode = ChristmasMusicMode.merryChristmas;
        break;
      case ChristmasMusicMode.merryChristmas:
        musicMode = ChristmasMusicMode.festiveCarols;
        break;
      case ChristmasMusicMode.festiveCarols:
        musicMode = ChristmasMusicMode.jingleBells;
        break;
    }
    if (_musicPlaying && musicEnabled) {
      _playActiveMusicTrack();
    } else if (previewIfPaused && musicEnabled) {
      _previewTrackIndex(_activeTrackIndex);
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
    stopPreview();
    _musicPlaying = true;
    _playActiveMusicTrack();
  }

  void _playActiveMusicTrack() {
    final trackIndex = _activeTrackIndex;
    final loopSingle = musicMode != ChristmasMusicMode.mix;
    unawaited(() async {
      try {
        if (_musicPlayer == null) {
          final player = AudioPlayer();
          _musicPlayer = player;
          unawaited(_musicCompleteSub?.cancel());
          _musicCompleteSub = player.onPlayerComplete.listen((_) {
            if (_musicPlaying &&
                musicEnabled &&
                musicMode == ChristmasMusicMode.mix) {
              _mixTrackIndex = (_mixTrackIndex + 1) % _trackTitles.length;
              _playActiveMusicTrack();
            }
          });
        }
        final player = _musicPlayer!;
        await player.setReleaseMode(
          loopSingle ? ReleaseMode.loop : ReleaseMode.stop,
        );
        await player.stop();
        if (!_musicPlaying || !musicEnabled) return;
        final wavBytes = _getMusicTrackBytes(trackIndex);
        await player.play(BytesSource(wavBytes, mimeType: 'audio/wav'));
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

  /// Reproduce una muestra corta (~2.4 s) del villancico seleccionado en Ajustes
  /// sin interferir con el bucle principal.
  void previewMusicMode(ChristmasMusicMode mode) {
    final trackIdx = switch (mode) {
      ChristmasMusicMode.mix => 0,
      ChristmasMusicMode.jingleBells => 0,
      ChristmasMusicMode.merryChristmas => 1,
      ChristmasMusicMode.festiveCarols => 2,
    };
    _previewTrackIndex(trackIdx);
  }

  void _previewTrackIndex(int trackIdx) {
    final normalized = trackIdx % _trackTitles.length;
    unawaited(() async {
      try {
        final clip = _cachedPreviewClips.putIfAbsent(
          normalized,
          () => _buildPreviewClip(_getMusicTrackBytes(normalized)),
        );
        final player = _previewPlayer ??=
            AudioPlayer()..setReleaseMode(ReleaseMode.stop);
        await player.stop();
        await player.play(BytesSource(clip, mimeType: 'audio/wav'));
      } catch (_) {}
    }());
  }

  void stopPreview() {
    unawaited(() async {
      try {
        await _previewPlayer?.stop();
      } catch (_) {}
    }());
  }

  static Uint8List _buildPreviewClip(Uint8List fullWav) {
    const maxSeconds = 2.4;
    const headerBytes = 44;
    final availableSamples = (fullWav.length - headerBytes) ~/ 2;
    final clipSamples = min(
      availableSamples,
      (_musicSampleRate * maxSeconds).round(),
    );
    if (clipSamples <= 0) return fullWav;

    final src = ByteData.sublistView(fullWav, headerBytes);
    final out = Int16List(clipSamples);
    final fadeStart = (clipSamples * 0.78).round();
    final fadeLen = max(1, clipSamples - fadeStart);

    for (int i = 0; i < clipSamples; i++) {
      var sample = src.getInt16(i * 2, Endian.little).toDouble();
      if (i >= fadeStart) {
        final factor = (1.0 - (i - fadeStart) / fadeLen).clamp(0.0, 1.0);
        sample *= factor;
      }
      out[i] = sample.round().clamp(-32768, 32767);
    }
    return _encodeWav(out, sampleRate: _musicSampleRate);
  }

  /// Usado en pruebas o reinicios de sesión para volver al primer tema del Mix.
  void resetMusicState() {
    musicEnabled = true;
    musicMode = ChristmasMusicMode.mix;
    _mixTrackIndex = 0;
    stopBackgroundMusic();
  }

  /// Exposición segura para pruebas unitarias de la síntesis de las 3 canciones.
  static List<Uint8List> synthesizeAllChristmasTracksForTest() => [
    _buildJingleBellsWav(),
    _buildMerryChristmasWav(),
    _buildFestiveCarolsWav(),
  ];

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

  void playFreezeGift() => _play(_freezeGiftWav, isChomp: false);

  void playShieldGift() => _play(_shieldGiftWav, isChomp: false);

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

  // -------------------------------------------------------------------
  // Generador de canciones navideñas 8-bit con armonía y cascabeles
  // (16000 Hz mono 16-bit: timbre brillante de cajita musical + cascabeles)
  // -------------------------------------------------------------------

  static const int _musicSampleRate = 16000;

  // Frecuencias musicales (escala temperada en Do mayor)
  static const double _c3 = 130.81;
  static const double _d3 = 146.83;
  static const double _e3 = 164.81;
  static const double _f3 = 174.61;
  static const double _g3 = 196.00;
  static const double _a3 = 220.00;

  static const double _d4 = 293.66;
  static const double _e4 = 329.63;
  static const double _f4 = 349.23;
  static const double _g4 = 392.00;
  static const double _a4 = 440.00;
  static const double _b4 = 493.88;

  static const double _c5 = 523.25;
  static const double _d5 = 587.33;
  static const double _e5 = 659.25;
  static const double _f5 = 698.46;
  static const double _fs5 = 739.99;
  static const double _g5 = 783.99;
  static const double _a5 = 880.00;
  static const double _b5 = 987.77;
  static const double _c6 = 1046.50;

  /// Canción 1: Cascabeles (Jingle Bells completo: Coro + Verso + Final alegre).
  static Uint8List _buildJingleBellsWav() {
    const notes = <_MusicNote>[
      // Coro parte A: "Jin-gle bells, jin-gle bells, jin-gle all the way"
      _MusicNote(_e5, harm: _c5, bass: _c3, beats: 2, bell: 1.0),
      _MusicNote(_e5, harm: _c5, bass: 0, beats: 2, bell: 0.55),
      _MusicNote(_e5, harm: _c5, bass: _g3, beats: 4, bell: 1.0),
      _MusicNote(_e5, harm: _c5, bass: _c3, beats: 2, bell: 1.0),
      _MusicNote(_e5, harm: _c5, bass: 0, beats: 2, bell: 0.55),
      _MusicNote(_e5, harm: _c5, bass: _g3, beats: 4, bell: 1.0),
      _MusicNote(_e5, harm: _c5, bass: _c3, beats: 2, bell: 1.0),
      _MusicNote(_g5, harm: _e5, bass: 0, beats: 2, bell: 0.55),
      _MusicNote(_c5, harm: _g4, bass: _g3, beats: 3, bell: 1.0),
      _MusicNote(_d5, harm: _b4, bass: 0, beats: 1),
      _MusicNote(_e5, harm: _c5, bass: _c3, beats: 6, bell: 1.0),
      _MusicNote(0, bass: _g3, beats: 2, bell: 0.55),

      // Coro parte B: "Oh what fun it is to ride in a one-horse open sleigh"
      _MusicNote(_f5, harm: _c5, bass: _f3, beats: 2, bell: 1.0),
      _MusicNote(_f5, harm: _c5, bass: 0, beats: 2, bell: 0.55),
      _MusicNote(_f5, harm: _a4, bass: _f3, beats: 3, bell: 1.0),
      _MusicNote(_f5, harm: _a4, bass: 0, beats: 1),
      _MusicNote(_f5, harm: _c5, bass: _c3, beats: 2, bell: 1.0),
      _MusicNote(_e5, harm: _c5, bass: 0, beats: 2, bell: 0.55),
      _MusicNote(_e5, harm: _c5, bass: _g3, beats: 2, bell: 1.0),
      _MusicNote(_e5, harm: _c5, bass: 0, beats: 1),
      _MusicNote(_e5, harm: _c5, bass: 0, beats: 1, bell: 0.55),
      _MusicNote(_e5, harm: _b4, bass: _d3, beats: 2, bell: 1.0),
      _MusicNote(_d5, harm: _b4, bass: 0, beats: 2, bell: 0.55),
      _MusicNote(_d5, harm: _a4, bass: _g3, beats: 2, bell: 1.0),
      _MusicNote(_e5, harm: _b4, bass: 0, beats: 2, bell: 0.55),
      _MusicNote(_d5, harm: _b4, bass: _g3, beats: 4, bell: 1.0),
      _MusicNote(_g5, harm: _d5, bass: _g3, beats: 4, bell: 1.0),

      // Coro cierre: "...in a one-horse open sleigh!"
      _MusicNote(_e5, harm: _c5, bass: _c3, beats: 2, bell: 1.0),
      _MusicNote(_e5, harm: _c5, bass: 0, beats: 2, bell: 0.55),
      _MusicNote(_e5, harm: _c5, bass: _g3, beats: 4, bell: 1.0),
      _MusicNote(_e5, harm: _c5, bass: _c3, beats: 2, bell: 1.0),
      _MusicNote(_e5, harm: _c5, bass: 0, beats: 2, bell: 0.55),
      _MusicNote(_e5, harm: _c5, bass: _g3, beats: 4, bell: 1.0),
      _MusicNote(_e5, harm: _c5, bass: _c3, beats: 2, bell: 1.0),
      _MusicNote(_g5, harm: _e5, bass: 0, beats: 2, bell: 0.55),
      _MusicNote(_c5, harm: _g4, bass: _g3, beats: 3, bell: 1.0),
      _MusicNote(_d5, harm: _b4, bass: 0, beats: 1),
      _MusicNote(_e5, harm: _c5, bass: _c3, beats: 6, bell: 1.0),
      _MusicNote(0, bass: _g3, beats: 2, bell: 0.55),
      _MusicNote(_f5, harm: _c5, bass: _f3, beats: 2, bell: 1.0),
      _MusicNote(_f5, harm: _c5, bass: 0, beats: 2, bell: 0.55),
      _MusicNote(_f5, harm: _a4, bass: _f3, beats: 3, bell: 1.0),
      _MusicNote(_f5, harm: _a4, bass: 0, beats: 1),
      _MusicNote(_f5, harm: _c5, bass: _c3, beats: 2, bell: 1.0),
      _MusicNote(_e5, harm: _c5, bass: 0, beats: 2, bell: 0.55),
      _MusicNote(_e5, harm: _c5, bass: _g3, beats: 2, bell: 1.0),
      _MusicNote(_e5, harm: _c5, bass: 0, beats: 2, bell: 0.55),
      _MusicNote(_g5, harm: _d5, bass: _g3, beats: 2, bell: 1.0),
      _MusicNote(_g5, harm: _d5, bass: 0, beats: 2, bell: 0.55),
      _MusicNote(_f5, harm: _b4, bass: _g3, beats: 2, bell: 1.0),
      _MusicNote(_d5, harm: _b4, bass: 0, beats: 2, bell: 0.55),
      _MusicNote(_c5, harm: _e4, bass: _c3, beats: 6, bell: 1.0),
      _MusicNote(0, bass: _g3, beats: 2, bell: 0.55),

      // Verso: "Dashing through the snow, in a one-horse open sleigh..."
      _MusicNote(_g4, harm: _e4, bass: _c3, beats: 2, bell: 0.7),
      _MusicNote(_e5, harm: _c5, bass: 0, beats: 2, bell: 0.5),
      _MusicNote(_d5, harm: _b4, bass: _g3, beats: 2, bell: 0.7),
      _MusicNote(_c5, harm: _g4, bass: 0, beats: 2, bell: 0.5),
      _MusicNote(_g4, harm: _e4, bass: _c3, beats: 6, bell: 0.9),
      _MusicNote(_g4, bass: 0, beats: 1),
      _MusicNote(_g4, bass: 0, beats: 1),
      _MusicNote(_g4, harm: _e4, bass: _c3, beats: 2, bell: 0.7),
      _MusicNote(_e5, harm: _c5, bass: 0, beats: 2, bell: 0.5),
      _MusicNote(_d5, harm: _b4, bass: _g3, beats: 2, bell: 0.7),
      _MusicNote(_c5, harm: _g4, bass: 0, beats: 2, bell: 0.5),
      _MusicNote(_a4, harm: _f4, bass: _f3, beats: 6, bell: 0.9),
      _MusicNote(0, bass: _c3, beats: 2, bell: 0.5),
      _MusicNote(_a4, harm: _f4, bass: _f3, beats: 2, bell: 0.7),
      _MusicNote(_f5, harm: _c5, bass: 0, beats: 2, bell: 0.5),
      _MusicNote(_e5, harm: _c5, bass: _g3, beats: 2, bell: 0.7),
      _MusicNote(_d5, harm: _b4, bass: 0, beats: 2, bell: 0.5),
      _MusicNote(_g5, harm: _d5, bass: _g3, beats: 2, bell: 1.0),
      _MusicNote(_g5, harm: _d5, bass: 0, beats: 2, bell: 0.55),
      _MusicNote(_a5, harm: _f5, bass: _f3, beats: 2, bell: 1.0),
      _MusicNote(_g5, harm: _d5, bass: 0, beats: 2, bell: 0.55),
      _MusicNote(_f5, harm: _b4, bass: _g3, beats: 2, bell: 1.0),
      _MusicNote(_d5, harm: _b4, bass: 0, beats: 2, bell: 0.55),
      _MusicNote(_c5, harm: _e4, bass: _c3, beats: 6, bell: 1.0),
      _MusicNote(0, bass: 0, beats: 2),
    ];
    return _synthesizeChristmasSong(notes, eighthNoteMs: 118);
  }

  /// Canción 2: ¡Feliz Navidad! (We Wish You a Merry Christmas completo en 3/4).
  static Uint8List _buildMerryChristmasWav() {
    const notes = <_MusicNote>[
      // Estribillo 1
      _MusicNote(_g4, bass: _g3, beats: 2, bell: 0.6),
      _MusicNote(_c5, harm: _e4, bass: _c3, beats: 2, bell: 1.0),
      _MusicNote(_c5, harm: _e4, bass: 0, beats: 1),
      _MusicNote(_d5, harm: _f4, bass: 0, beats: 1, bell: 0.55),
      _MusicNote(_c5, harm: _e4, bass: 0, beats: 1),
      _MusicNote(_b4, harm: _d4, bass: 0, beats: 1, bell: 0.55),
      _MusicNote(_a4, harm: _f4, bass: _f3, beats: 2, bell: 1.0),
      _MusicNote(_a4, harm: _f4, bass: 0, beats: 2, bell: 0.55),
      _MusicNote(_a4, harm: _f4, bass: _c3, beats: 2, bell: 0.55),

      _MusicNote(_d5, harm: _f4, bass: _d3, beats: 2, bell: 1.0),
      _MusicNote(_d5, harm: _f4, bass: 0, beats: 1),
      _MusicNote(_e5, harm: _g4, bass: 0, beats: 1, bell: 0.55),
      _MusicNote(_d5, harm: _f4, bass: 0, beats: 1),
      _MusicNote(_c5, harm: _e4, bass: 0, beats: 1, bell: 0.55),
      _MusicNote(_b4, harm: _g4, bass: _g3, beats: 2, bell: 1.0),
      _MusicNote(_g4, harm: _d4, bass: 0, beats: 2, bell: 0.55),
      _MusicNote(_g4, harm: _d4, bass: _g3, beats: 2, bell: 0.55),

      _MusicNote(_e5, harm: _g4, bass: _e3, beats: 2, bell: 1.0),
      _MusicNote(_e5, harm: _g4, bass: 0, beats: 1),
      _MusicNote(_f5, harm: _a4, bass: 0, beats: 1, bell: 0.55),
      _MusicNote(_e5, harm: _g4, bass: 0, beats: 1),
      _MusicNote(_d5, harm: _f4, bass: 0, beats: 1, bell: 0.55),
      _MusicNote(_c5, harm: _e4, bass: _a3, beats: 2, bell: 1.0),
      _MusicNote(_a4, harm: _e4, bass: 0, beats: 2, bell: 0.55),
      _MusicNote(_g4, bass: _f3, beats: 1),
      _MusicNote(_g4, bass: 0, beats: 1, bell: 0.55),

      _MusicNote(_a4, harm: _f4, bass: _f3, beats: 2, bell: 1.0),
      _MusicNote(_d5, harm: _f4, bass: _g3, beats: 2, bell: 0.7),
      _MusicNote(_b4, harm: _g4, bass: _g3, beats: 2, bell: 0.7),
      _MusicNote(_c5, harm: _e4, bass: _c3, beats: 4, bell: 1.0),
      _MusicNote(0, bass: _g3, beats: 2, bell: 0.5),

      // Puente: "Good tidings we bring to you and your kin..."
      _MusicNote(_g4, bass: _g3, beats: 2, bell: 0.6),
      _MusicNote(_c5, harm: _g4, bass: _c3, beats: 2, bell: 1.0),
      _MusicNote(_c5, harm: _g4, bass: 0, beats: 2, bell: 0.55),
      _MusicNote(_c5, harm: _g4, bass: _c3, beats: 2, bell: 0.55),
      _MusicNote(_b4, harm: _g4, bass: _g3, beats: 4, bell: 1.0),
      _MusicNote(_b4, harm: _g4, bass: 0, beats: 2, bell: 0.55),
      _MusicNote(_c5, harm: _a4, bass: _a3, beats: 2, bell: 1.0),
      _MusicNote(_b4, harm: _g4, bass: 0, beats: 2, bell: 0.55),
      _MusicNote(_a4, harm: _f4, bass: _f3, beats: 2, bell: 0.55),
      _MusicNote(_g4, harm: _d4, bass: _g3, beats: 4, bell: 1.0),
      _MusicNote(_d5, harm: _b4, bass: 0, beats: 2, bell: 0.55),

      _MusicNote(_e5, harm: _c5, bass: _c3, beats: 2, bell: 1.0),
      _MusicNote(_d5, harm: _b4, bass: 0, beats: 2, bell: 0.55),
      _MusicNote(_c5, harm: _a4, bass: _a3, beats: 2, bell: 0.55),
      _MusicNote(_g5, harm: _d5, bass: _g3, beats: 2, bell: 1.0),
      _MusicNote(_g4, harm: _d4, bass: 0, beats: 2, bell: 0.55),
      _MusicNote(_g4, bass: _g3, beats: 1),
      _MusicNote(_g4, bass: 0, beats: 1, bell: 0.55),
      _MusicNote(_a4, harm: _f4, bass: _f3, beats: 2, bell: 1.0),
      _MusicNote(_d5, harm: _f4, bass: _g3, beats: 2, bell: 0.7),
      _MusicNote(_b4, harm: _g4, bass: _g3, beats: 2, bell: 0.7),
      _MusicNote(_c5, harm: _g4, bass: _c3, beats: 4, bell: 1.0),
      _MusicNote(0, bass: _g3, beats: 2, bell: 0.5),

      // Cierre festivo con armonía brillante y cascabeles
      _MusicNote(_g4, bass: _g3, beats: 2, bell: 0.8),
      _MusicNote(_c5, harm: _g4, bass: _c3, beats: 2, bell: 1.0),
      _MusicNote(_c5, harm: _g4, bass: 0, beats: 1),
      _MusicNote(_d5, harm: _a4, bass: 0, beats: 1, bell: 0.65),
      _MusicNote(_c5, harm: _g4, bass: 0, beats: 1),
      _MusicNote(_b4, harm: _g4, bass: 0, beats: 1, bell: 0.65),
      _MusicNote(_a4, harm: _f4, bass: _f3, beats: 2, bell: 1.0),
      _MusicNote(_a4, harm: _f4, bass: 0, beats: 2, bell: 0.65),
      _MusicNote(_a4, harm: _f4, bass: _c3, beats: 2, bell: 0.65),
      _MusicNote(_d5, harm: _a4, bass: _d3, beats: 2, bell: 1.0),
      _MusicNote(_d5, harm: _a4, bass: 0, beats: 1),
      _MusicNote(_e5, harm: _c5, bass: 0, beats: 1, bell: 0.65),
      _MusicNote(_d5, harm: _a4, bass: 0, beats: 1),
      _MusicNote(_c5, harm: _a4, bass: 0, beats: 1, bell: 0.65),
      _MusicNote(_b4, harm: _g4, bass: _g3, beats: 2, bell: 1.0),
      _MusicNote(_g4, harm: _d4, bass: 0, beats: 2, bell: 0.65),
      _MusicNote(_g4, harm: _d4, bass: _g3, beats: 2, bell: 0.65),
      _MusicNote(_e5, harm: _c5, bass: _e3, beats: 2, bell: 1.0),
      _MusicNote(_e5, harm: _c5, bass: 0, beats: 1),
      _MusicNote(_f5, harm: _c5, bass: 0, beats: 1, bell: 0.65),
      _MusicNote(_e5, harm: _c5, bass: 0, beats: 1),
      _MusicNote(_d5, harm: _b4, bass: 0, beats: 1, bell: 0.65),
      _MusicNote(_c5, harm: _a4, bass: _a3, beats: 2, bell: 1.0),
      _MusicNote(_a4, harm: _e4, bass: 0, beats: 2, bell: 0.65),
      _MusicNote(_g4, bass: _f3, beats: 1),
      _MusicNote(_g4, bass: 0, beats: 1, bell: 0.65),
      _MusicNote(_a4, harm: _f4, bass: _f3, beats: 2, bell: 1.0),
      _MusicNote(_d5, harm: _b4, bass: _g3, beats: 2, bell: 0.8),
      _MusicNote(_b4, harm: _g4, bass: _g3, beats: 2, bell: 0.8),
      _MusicNote(_c5, harm: _e4, bass: _c3, beats: 6, bell: 1.0),
      _MusicNote(0, bass: 0, beats: 2),
    ];
    return _synthesizeChristmasSong(notes, eighthNoteMs: 138);
  }

  /// Canción 3: Villancico festivo (Deck the Halls + ¡Al Mundo Paz! / Joy to the World).
  static Uint8List _buildFestiveCarolsWav() {
    const notes = <_MusicNote>[
      // Deck the Halls — Frase 1
      _MusicNote(_g5, harm: _e5, bass: _c3, beats: 3, bell: 1.0),
      _MusicNote(_f5, harm: _d5, bass: 0, beats: 1),
      _MusicNote(_e5, harm: _c5, bass: _g3, beats: 2, bell: 0.8),
      _MusicNote(_d5, harm: _b4, bass: 0, beats: 2, bell: 0.55),
      _MusicNote(_c5, harm: _g4, bass: _c3, beats: 2, bell: 1.0),
      _MusicNote(_d5, harm: _b4, bass: 0, beats: 2, bell: 0.55),
      _MusicNote(_e5, harm: _c5, bass: _g3, beats: 2, bell: 0.8),
      _MusicNote(_c5, harm: _g4, bass: 0, beats: 2, bell: 0.55),
      _MusicNote(_d5, harm: _b4, bass: _g3, beats: 1, bell: 0.8),
      _MusicNote(_e5, harm: _c5, bass: 0, beats: 1),
      _MusicNote(_f5, harm: _d5, bass: _f3, beats: 1, bell: 0.6),
      _MusicNote(_d5, harm: _b4, bass: 0, beats: 1),
      _MusicNote(_e5, harm: _c5, bass: _c3, beats: 3, bell: 1.0),
      _MusicNote(_d5, harm: _b4, bass: 0, beats: 1),
      _MusicNote(_c5, harm: _g4, bass: _g3, beats: 2, bell: 0.8),
      _MusicNote(_b4, harm: _g4, bass: _g3, beats: 2, bell: 0.6),
      _MusicNote(_c5, harm: _e4, bass: _c3, beats: 4, bell: 1.0),

      // Deck the Halls — Puente brillante ("Don we now our gay apparel...")
      _MusicNote(_d5, harm: _b4, bass: _g3, beats: 3, bell: 1.0),
      _MusicNote(_e5, harm: _c5, bass: 0, beats: 1),
      _MusicNote(_f5, harm: _d5, bass: _g3, beats: 2, bell: 0.7),
      _MusicNote(_d5, harm: _b4, bass: 0, beats: 2, bell: 0.55),
      _MusicNote(_e5, harm: _c5, bass: _c3, beats: 3, bell: 1.0),
      _MusicNote(_f5, harm: _d5, bass: 0, beats: 1),
      _MusicNote(_g5, harm: _e5, bass: _c3, beats: 2, bell: 0.8),
      _MusicNote(_d5, harm: _b4, bass: _g3, beats: 2, bell: 0.55),
      _MusicNote(_e5, harm: _c5, bass: _a3, beats: 1, bell: 0.8),
      _MusicNote(_fs5, harm: _d5, bass: 0, beats: 1),
      _MusicNote(_g5, harm: _d5, bass: _g3, beats: 2, bell: 0.9),
      _MusicNote(_a5, harm: _e5, bass: _d3, beats: 1, bell: 0.8),
      _MusicNote(_b5, harm: _g5, bass: 0, beats: 1),
      _MusicNote(_c6, harm: _g5, bass: _c3, beats: 2, bell: 1.0),
      _MusicNote(_b5, harm: _g5, bass: _g3, beats: 2, bell: 0.8),
      _MusicNote(_a5, harm: _fs5, bass: _d3, beats: 2, bell: 0.6),
      _MusicNote(_g5, harm: _d5, bass: _g3, beats: 4, bell: 1.0),

      // Deck the Halls — Cierre ("Fa la la la la!")
      _MusicNote(_g5, harm: _e5, bass: _c3, beats: 3, bell: 1.0),
      _MusicNote(_f5, harm: _d5, bass: 0, beats: 1),
      _MusicNote(_e5, harm: _c5, bass: _g3, beats: 2, bell: 0.8),
      _MusicNote(_d5, harm: _b4, bass: 0, beats: 2, bell: 0.55),
      _MusicNote(_c5, harm: _g4, bass: _c3, beats: 2, bell: 1.0),
      _MusicNote(_d5, harm: _b4, bass: 0, beats: 2, bell: 0.55),
      _MusicNote(_e5, harm: _c5, bass: _g3, beats: 2, bell: 0.8),
      _MusicNote(_c5, harm: _g4, bass: 0, beats: 2, bell: 0.55),
      _MusicNote(_a5, harm: _f5, bass: _f3, beats: 1, bell: 1.0),
      _MusicNote(_a5, harm: _f5, bass: 0, beats: 1),
      _MusicNote(_a5, harm: _f5, bass: _f3, beats: 1, bell: 0.6),
      _MusicNote(_a5, harm: _f5, bass: 0, beats: 1),
      _MusicNote(_g5, harm: _e5, bass: _c3, beats: 3, bell: 1.0),
      _MusicNote(_f5, harm: _d5, bass: 0, beats: 1),
      _MusicNote(_e5, harm: _c5, bass: _g3, beats: 2, bell: 0.8),
      _MusicNote(_d5, harm: _b4, bass: _g3, beats: 2, bell: 0.6),
      _MusicNote(_c5, harm: _e4, bass: _c3, beats: 4, bell: 1.0),

      // ¡Al Mundo Paz! (Joy to the World — cierre triunfal de campanas!)
      _MusicNote(_c6, harm: _e5, bass: _c3, beats: 4, bell: 1.0),
      _MusicNote(_b5, harm: _d5, bass: _g3, beats: 3, bell: 0.9),
      _MusicNote(_a5, harm: _f5, bass: 0, beats: 1),
      _MusicNote(_g5, harm: _e5, bass: _c3, beats: 6, bell: 1.0),
      _MusicNote(_f5, harm: _d5, bass: _f3, beats: 2, bell: 0.7),
      _MusicNote(_e5, harm: _c5, bass: _c3, beats: 4, bell: 1.0),
      _MusicNote(_d5, harm: _b4, bass: _g3, beats: 4, bell: 0.9),
      _MusicNote(_c5, harm: _e4, bass: _c3, beats: 6, bell: 1.0),
      _MusicNote(_g5, harm: _e5, bass: _g3, beats: 2, bell: 0.8),
      _MusicNote(_a5, harm: _f5, bass: _f3, beats: 6, bell: 1.0),
      _MusicNote(_a5, harm: _f5, bass: _f3, beats: 2, bell: 0.7),
      _MusicNote(_b5, harm: _g5, bass: _g3, beats: 6, bell: 1.0),
      _MusicNote(_b5, harm: _g5, bass: _g3, beats: 2, bell: 0.7),
      _MusicNote(_c6, harm: _e5, bass: _c3, beats: 6, bell: 1.0),
      _MusicNote(0, bass: 0, beats: 2),
    ];
    return _synthesizeChristmasSong(notes, eighthNoteMs: 118);
  }

  /// Sintetiza una pista navideña completa con timbre cálido de cajita musical
  /// retro, armonía, bajo suave y percusión brillante de cascabeles.
  static Uint8List _synthesizeChristmasSong(
    List<_MusicNote> notes, {
    required int eighthNoteMs,
  }) {
    final samplesPerBeat = (_musicSampleRate * eighthNoteMs / 1000).round();
    int totalBeats = 0;
    for (final n in notes) {
      totalBeats += n.beats;
    }
    final samples = Int16List(totalBeats * samplesPerBeat);
    int cursor = 0;
    int noiseSeed = 2463534242;

    for (final note in notes) {
      final count = note.beats * samplesPerBeat;
      double leadPhase = 0;
      double harmPhase = 0;
      double bassPhase = 0;

      for (int i = 0; i < count; i++) {
        final t = i / count;
        final sec = i / _musicSampleRate;
        // Envolvente tipo campanilla/celesta: ataque limpio y decaimiento natural
        final attack = sec < 0.012 ? sec / 0.012 : 1.0;
        final release = t > 0.86 ? (1.0 - t) / 0.14 : 1.0;
        final pluckDecay = exp(-sec * 2.1);
        final leadEnv = attack * release * (0.45 + 0.55 * pluckDecay);

        double sample = 0;

        if (note.lead > 0) {
          leadPhase += 2 * pi * note.lead / _musicSampleRate;
          final tri = (2 / pi) * asin(sin(leadPhase));
          final bellColor =
              0.56 * sin(leadPhase) + 0.24 * sin(2 * leadPhase) + 0.20 * tri;
          sample += bellColor * 0.125 * leadEnv;
        }

        if (note.harm > 0) {
          harmPhase += 2 * pi * note.harm / _musicSampleRate;
          sample += sin(harmPhase) * 0.055 * leadEnv;
        }

        if (note.bass > 0) {
          bassPhase += 2 * pi * note.bass / _musicSampleRate;
          final bassEnv = attack * release * (0.6 + 0.4 * exp(-sec * 1.4));
          sample +=
              (0.8 * sin(bassPhase) + 0.2 * sin(2 * bassPhase)) *
              0.082 *
              bassEnv;
        }

        // Percusión de cascabeles (sleigh bells): ráfaga metálica cristalina
        if (note.bell > 0 && sec < 0.12) {
          final bellEnv = exp(-sec * 28.0) * (sec < 0.004 ? sec / 0.004 : 1.0);
          noiseSeed = (noiseSeed * 1103515245 + 12345) & 0x7fffffff;
          final white = (noiseSeed / 0x7fffffff) * 2.0 - 1.0;
          final shimmer =
              0.30 * sin(2 * pi * 3136 * sec) +
              0.28 * sin(2 * pi * 4186 * sec) +
              0.24 * sin(2 * pi * 5274 * sec) +
              0.18 * sin(2 * pi * 6644 * sec);
          sample += (shimmer * 0.65 + white * 0.35) * 0.052 * note.bell * bellEnv;
        }

        samples[cursor + i] = (sample * 32767).round().clamp(-32768, 32767);
      }
      cursor += count;
    }

    return _encodeWav(samples, sampleRate: _musicSampleRate);
  }

  static double _envelope(double t) {
    if (t < 0.08) return t / 0.08;
    if (t > 0.85) return (1.0 - t) / 0.15;
    return 1.0;
  }

  static Uint8List _encodeWav(
    Int16List samples, {
    int sampleRate = _sampleRate,
  }) {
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
    buffer.setUint32(24, sampleRate, Endian.little);
    buffer.setUint32(28, sampleRate * 2, Endian.little); // Byte rate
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
