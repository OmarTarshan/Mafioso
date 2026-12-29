import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

enum MafiosoSound {
  uiTap('sounds/ui_tap.wav'),
  cardFlip('sounds/card_flip.wav'),
  clueReveal('sounds/clue_reveal.wav'),
  timerTick('sounds/timer_tick.wav'),
  voteCast('sounds/vote_cast.wav'),
  jailStamp('sounds/jail_stamp.wav'),
  innocentsWin('sounds/innocents_win.wav'),
  mafiosoWin('sounds/mafioso_win.wav');

  final String assetPath;
  const MafiosoSound(this.assetPath);
}

/// Preloaded Calm, Warm Acoustic / Noir Audio & Haptics service.
class SoundService {
  final Map<MafiosoSound, AudioPlayer> _players = {};
  bool soundEnabled = true;
  bool hapticsEnabled = true;
  bool _initialized = false;

  Future<void> init({
    required bool soundEnabled,
    required bool hapticsEnabled,
  }) async {
    this.soundEnabled = soundEnabled;
    this.hapticsEnabled = hapticsEnabled;
    if (_initialized) return;
    _initialized = true;

    for (final sound in MafiosoSound.values) {
      try {
        final player = AudioPlayer();
        await player.setReleaseMode(ReleaseMode.stop);
        await player.setVolume(sound == MafiosoSound.timerTick ? 0.55 : 0.80);
        await player.setSource(AssetSource(sound.assetPath));
        _players[sound] = player;
      } catch (_) {
        // Ignore on headless test environments without audio plugin
      }
    }
  }

  void updatePrefs({required bool soundEnabled, required bool hapticsEnabled}) {
    this.soundEnabled = soundEnabled;
    this.hapticsEnabled = hapticsEnabled;
  }

  Future<void> play(MafiosoSound sound, {bool haptic = true}) async {
    if (haptic && hapticsEnabled) {
      switch (sound) {
        case MafiosoSound.jailStamp:
        case MafiosoSound.mafiosoWin:
        case MafiosoSound.innocentsWin:
          await HapticFeedback.heavyImpact();
          break;
        case MafiosoSound.clueReveal:
        case MafiosoSound.voteCast:
          await HapticFeedback.mediumImpact();
          break;
        case MafiosoSound.uiTap:
        case MafiosoSound.cardFlip:
        case MafiosoSound.timerTick:
          await HapticFeedback.selectionClick();
          break;
      }
    }

    if (!soundEnabled) return;
    try {
      final player = _players[sound];
      if (player != null) {
        await player.stop();
        await player.play(AssetSource(sound.assetPath));
      } else {
        final fallback = AudioPlayer();
        await fallback.setVolume(0.75);
        await fallback.play(AssetSource(sound.assetPath));
      }
    } catch (_) {
      // Non-fatal audio playback fallback
    }
  }

  Future<void> playTap() => play(MafiosoSound.uiTap, haptic: true);

  Future<void> lightHaptic() async {
    if (hapticsEnabled) {
      await HapticFeedback.lightImpact();
    }
  }

  Future<void> mediumHaptic() async {
    if (hapticsEnabled) {
      await HapticFeedback.mediumImpact();
    }
  }

  Future<void> heavyHaptic() async {
    if (hapticsEnabled) {
      await HapticFeedback.heavyImpact();
    }
  }

  Future<void> dispose() async {
    for (final player in _players.values) {
      await player.dispose();
    }
    _players.clear();
  }
}
