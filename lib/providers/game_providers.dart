import 'dart:async';
import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/case_model.dart';
import '../models/game_models.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import '../services/supabase_service.dart';

final storageServiceProvider = Provider<StorageService>((ref) {
  throw UnimplementedError('StorageService must be overridden in main()');
});

final soundServiceProvider = Provider<SoundService>((ref) {
  throw UnimplementedError('SoundService must be overridden in main()');
});

final supabaseServiceProvider = Provider<SupabaseService>((ref) {
  throw UnimplementedError('SupabaseService must be overridden in main()');
});

class PrefsNotifier extends StateNotifier<UserPrefs> {
  final StorageService _storage;
  final SoundService _sound;

  PrefsNotifier(this._storage, this._sound) : super(_storage.userPrefs);

  Future<void> toggleSound() async {
    final updated = state.copyWith(soundEnabled: !state.soundEnabled);
    state = await _storage.saveUserPrefs(updated);
    _sound.updatePrefs(
      soundEnabled: state.soundEnabled,
      hapticsEnabled: state.hapticsEnabled,
    );
  }

  Future<void> toggleHaptics() async {
    final updated = state.copyWith(hapticsEnabled: !state.hapticsEnabled);
    state = await _storage.saveUserPrefs(updated);
    _sound.updatePrefs(
      soundEnabled: state.soundEnabled,
      hapticsEnabled: state.hapticsEnabled,
    );
  }

  Future<void> setDefaultTimerSeconds(int seconds) async {
    final updated = state.copyWith(defaultTimerSeconds: seconds);
    state = await _storage.saveUserPrefs(updated);
  }

  Future<void> setLastDisplayName(String name) async {
    final updated = state.copyWith(lastDisplayName: name.trim());
    state = await _storage.saveUserPrefs(updated);
  }

  Future<void> toggleTheme() async {
    final updated = state.copyWith(isDarkMode: !state.isDarkMode);
    state = await _storage.saveUserPrefs(updated);
  }
}

final prefsProvider = StateNotifierProvider<PrefsNotifier, UserPrefs>((ref) {
  return PrefsNotifier(
    ref.watch(storageServiceProvider),
    ref.watch(soundServiceProvider),
  );
});

class StatsNotifier extends StateNotifier<UserStats> {
  final StorageService _storage;
  StatsNotifier(this._storage) : super(_storage.userStats);

  Future<void> recordResult({required bool innocentsWon}) async {
    state = await _storage.recordGameResult(innocentsWon: innocentsWon);
  }

  void refresh() {
    state = _storage.userStats;
  }
}

final statsProvider = StateNotifierProvider<StatsNotifier, UserStats>((ref) {
  return StatsNotifier(ref.watch(storageServiceProvider));
});

/// Unified Game State Machine powering both Single Phone and Online Room modes.
class GameController extends StateNotifier<GameState> {
  final StorageService _storage;
  final SoundService _sound;
  final SupabaseService _supabase;
  final StatsNotifier _stats;
  final Random _random = Random();

  Timer? _countdownTimer;
  Timer? _hostTransferTimer;
  Timer? _lobbyFallbackPollTimer;
  RealtimeChannel? _roomChannel;
  Set<String> _onlineUserIds = {};
  bool _resultRecordedForCurrentGame = false;

  GameController(this._storage, this._sound, this._supabase, this._stats)
      : super(const GameState());

  int _cluesForPlayerCount(int count) {
    if (count <= 4) return 3;
    if (count == 5) return 4;
    return 5;
  }

  // ===========================================================================
  // 1. LOBBY SETUP — SINGLE PHONE MODE
  // ===========================================================================
  void startSinglePhoneLobby() {
    _cleanupTimersAndSubscriptions();
    final defaultTimer = _storage.userPrefs.defaultTimerSeconds;
    state = GameState(
      mode: GameMode.singlePhone,
      phase: GamePhase.lobby,
      mafiosoCount: 1,
      timerTotalSeconds: defaultTimer,
      timerRemainingSeconds: defaultTimer,
      players: const [
        PlayerState(id: 'p_1', name: 'اللاعب 1'),
        PlayerState(id: 'p_2', name: 'اللاعب 2'),
        PlayerState(id: 'p_3', name: 'اللاعب 3'),
        PlayerState(id: 'p_4', name: 'اللاعب 4'),
      ],
    );
  }

  void setSinglePhonePlayers(List<String> names) {
    final clampedCount = names.length.clamp(4, 8);
    final players = <PlayerState>[];
    final seenNames = <String, int>{};

    for (var i = 0; i < clampedCount; i++) {
      final raw = i < names.length ? names[i].trim() : '';
      final base = raw.isEmpty ? 'اللاعب ${i + 1}' : raw;
      final count = (seenNames[base] ?? 0) + 1;
      seenNames[base] = count;
      final uniqueName = count == 1 ? base : '$base ($count)';
      players.add(PlayerState(id: 'p_${i + 1}', name: uniqueName));
    }

    final lockedMafioso = players.length <= 5 ? 1 : state.mafiosoCount.clamp(1, 2);
    state = state.copyWith(
      players: players,
      mafiosoCount: lockedMafioso,
      clearError: true,
    );
  }

  void setSinglePhonePlayerCount(int count, List<String> currentNames) {
    final target = count.clamp(4, 8);
    final adjusted = List<String>.generate(
      target,
      (i) => i < currentNames.length ? currentNames[i] : '',
    );
    setSinglePhonePlayers(adjusted);
  }

  void setMafiosoCount(int count) {
    final allowed = state.players.length >= 6 ? count.clamp(1, 2) : 1;
    state = state.copyWith(mafiosoCount: allowed);
    if (state.mode == GameMode.onlineRoom &&
        state.isHost &&
        state.roomId != null) {
      _supabase.updateRoom(state.roomId!, {'mafioso_count': allowed});
    }
  }

  void setSelectedCase(CaseModel selectedCase) {
    state = state.copyWith(activeCase: selectedCase, clearError: true);
  }

  Future<CaseModel?> generateAiCase({String? themeIdea}) async {
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      final generated = await _supabase.generateAiCase(themeIdea: themeIdea);
      await _storage.saveAiCase(generated);
      state = state.copyWith(
        activeCase: generated,
        isBusy: false,
        clearError: true,
      );
      await _sound.play(MafiosoSound.cardFlip);
      return generated;
    } catch (_) {
      // Smooth offline fallback to an unplayed case from the local bank
      final fallback = _storage.pickRandomUnplayedCase(
        excludeId: state.activeCase?.id,
      );
      state = state.copyWith(
        activeCase: fallback ?? state.activeCase,
        isBusy: false,
        errorMessage: fallback != null
            ? 'تعذر الاتصال لتوليد قضية بالذكاء الاصطناعي — اخترنا لك قضية حماسية من البنك الأوفلاين!'
            : 'تعذر الاتصال لتوليد قضية جديدة، جرب مرة تانية.',
      );
      return fallback;
    }
  }

  // ===========================================================================
  // 2. LOBBY SETUP — ONLINE ROOM MODE (SUPABASE REALTIME + PRESENCE)
  // ===========================================================================
  Future<bool> createOnlineRoom(String displayName) async {
    _cleanupTimersAndSubscriptions();
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      final res = await _supabase.createRoom(
        hostDisplayName: displayName,
        timerSeconds: _storage.userPrefs.defaultTimerSeconds,
      );
      final room = res['room'] as Map<String, dynamic>;
      final player = res['player'] as Map<String, dynamic>;
      final roomId = room['id'].toString();
      final userId = _supabase.currentUserId!;

      state = GameState(
        mode: GameMode.onlineRoom,
        phase: GamePhase.lobby,
        roomId: roomId,
        roomCode: room['code'].toString(),
        hostUserId: room['host_user_id'].toString(),
        localPlayerId: player['id'].toString(),
        localUserId: userId,
        mafiosoCount: (room['mafioso_count'] as num?)?.toInt() ?? 1,
        timerTotalSeconds: (room['timer_seconds'] as num?)?.toInt() ?? 150,
        timerRemainingSeconds: (room['timer_seconds'] as num?)?.toInt() ?? 150,
        players: [
          PlayerState(
            id: player['id'].toString(),
            userId: userId,
            name: player['display_name'].toString(),
          ),
        ],
      );

      _subscribeToOnlineRoom(roomId, userId);
      await _syncOnlineRoomFromDb();
      return true;
    } catch (e) {
      state = state.copyWith(
        isBusy: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
      return false;
    }
  }

  Future<bool> joinOnlineRoom(String code, String displayName) async {
    _cleanupTimersAndSubscriptions();
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      final res = await _supabase.joinRoom(
        rawCode: code,
        displayName: displayName,
      );
      final room = res['room'] as Map<String, dynamic>;
      final player = res['player'] as Map<String, dynamic>;
      final roomId = room['id'].toString();
      final userId = _supabase.currentUserId!;

      state = GameState(
        mode: GameMode.onlineRoom,
        phase: GamePhaseX.fromDb(room['status']?.toString()),
        roomId: roomId,
        roomCode: room['code'].toString(),
        hostUserId: room['host_user_id'].toString(),
        localPlayerId: player['id'].toString(),
        localUserId: userId,
        mafiosoCount: (room['mafioso_count'] as num?)?.toInt() ?? 1,
        timerTotalSeconds: (room['timer_seconds'] as num?)?.toInt() ?? 150,
        timerRemainingSeconds: (room['timer_seconds'] as num?)?.toInt() ?? 150,
      );

      _subscribeToOnlineRoom(roomId, userId);
      await _syncOnlineRoomFromDb();
      return true;
    } catch (e) {
      state = state.copyWith(
        isBusy: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
      return false;
    }
  }

  void _subscribeToOnlineRoom(String roomId, String userId) {
    _roomChannel = _supabase.subscribeToRoom(
      roomId: roomId,
      userId: userId,
      onDatabaseChanged: () {
        _syncOnlineRoomFromDb();
      },
      onPresenceSync: (onlineIds) {
        _onlineUserIds = onlineIds;
        _evaluateHostPresenceFailover();
      },
    );

    // Lightweight 4-second fallback poll in Lobby only in case WebSocket reconnects slowly
    _lobbyFallbackPollTimer?.cancel();
    _lobbyFallbackPollTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (state.mode == GameMode.onlineRoom &&
          state.phase == GamePhase.lobby &&
          state.roomId != null) {
        _syncOnlineRoomFromDb();
      } else if (state.phase != GamePhase.lobby) {
        _lobbyFallbackPollTimer?.cancel();
        _lobbyFallbackPollTimer = null;
      }
    });
  }

  Future<void> retryLoadSecretCard() async {
    if (state.mode != GameMode.onlineRoom || state.roomId == null) return;
    state = state.copyWith(isBusy: true, clearSecretCardError: true);
    await _syncOnlineRoomFromDb();
  }

  /// Automatic 30-second host handover via Supabase Presence.
  void _evaluateHostPresenceFailover() {
    if (state.mode != GameMode.onlineRoom || state.roomId == null) return;
    final currentHost = state.hostUserId;
    if (currentHost == null) return;

    if (_onlineUserIds.contains(currentHost)) {
      _hostTransferTimer?.cancel();
      _hostTransferTimer = null;
      return;
    }

    if (_hostTransferTimer != null) return;
    _hostTransferTimer = Timer(const Duration(seconds: 30), () async {
      _hostTransferTimer = null;
      if (state.mode != GameMode.onlineRoom || state.roomId == null) return;
      if (_onlineUserIds.contains(state.hostUserId)) return;

      // Pick oldest online player (players list is ordered by joined_at ASC)
      final candidate = state.players.where(
        (p) => p.userId != null && _onlineUserIds.contains(p.userId),
      );
      if (candidate.isEmpty) return;
      final nextHost = candidate.first;
      if (nextHost.userId == state.localUserId) {
        try {
          await _supabase.claimHostTransfer(
            roomId: state.roomId!,
            newHostUserId: nextHost.userId!,
          );
        } catch (_) {}
      }
    });
  }

  Future<void> _syncOnlineRoomFromDb() async {
    final roomId = state.roomId;
    if (roomId == null || state.mode != GameMode.onlineRoom) return;

    try {
      final room = await _supabase.fetchRoom(roomId);
      if (room == null) return;
      final publicPlayers = await _supabase.fetchPublicPlayers(roomId);
      final newPhase = GamePhaseX.fromDb(room['status']?.toString());
      final oldPhase = state.phase;

      CaseModel? caseModel = state.activeCase;
      if (room['case_payload'] is Map) {
        caseModel = CaseModel.fromJson(
          Map<String, dynamic>.from(room['case_payload'] as Map),
        );
      }

      SecretCardData? mySecret;
      String? secretError;
      if (newPhase != GamePhase.lobby) {
        try {
          mySecret = await _supabase.fetchMySecretCard(roomId);
        } catch (e) {
          secretError = e.toString().replaceFirst('Exception: ', '');
        }
      }

      final mappedPlayers = publicPlayers.map((row) {
        final pid = row['id'].toString();
        final isMe = pid == state.localPlayerId;
        final roleName = row['role_name']?.toString();
        final roleJob = row['role_job']?.toString();
        final avatarKey = row['avatar_key']?.toString();
        RoleModel? role;
        if (isMe && mySecret != null) {
          role = mySecret.role;
        } else if (roleName != null && roleJob != null) {
          role = RoleModel(
            id: (row['role_id'] ?? '').toString(),
            name: roleName,
            job: roleJob,
            stance: (row['role_stance'] ?? '').toString(),
            avatarKey: avatarKey,
          );
        }

        final bool? isMafioso = isMe && mySecret != null
            ? mySecret.isMafioso
            : (row['is_mafioso'] is bool ? row['is_mafioso'] as bool : null);

        return PlayerState(
          id: pid,
          userId: row['user_id']?.toString(),
          name: (row['display_name'] ?? '').toString(),
          role: role,
          isMafioso: isMafioso,
          isReady: row['is_ready'] == true,
          isEliminated: row['is_eliminated'] == true,
          eliminatedRound: (row['eliminated_round'] as num?)?.toInt(),
          partnerLabel: isMe ? mySecret?.partnerLabel : null,
        );
      }).toList();

      final roundNumber = (room['current_round'] as num?)?.toInt() ?? 1;
      final isTieBreaker = room['is_tie_breaker'] == true;
      final votePhaseKey = newPhase == GamePhase.juryVoting
          ? 'jury_voting'
          : (isTieBreaker ? 'tie_breaker' : 'voting');

      Map<String, String> votesMap = {};
      if (newPhase == GamePhase.voting || newPhase == GamePhase.juryVoting) {
        final voteRows = await _supabase.fetchVotes(
          roomId: roomId,
          roundNumber: roundNumber,
          phase: votePhaseKey,
        );
        for (final v in voteRows) {
          votesMap[v['voter_player_id'].toString()] =
              v['target_player_id'].toString();
        }
      }

      final winnerStr = room['winner']?.toString();
      final winner = winnerStr == 'innocents'
          ? WinnerSide.innocents
          : (winnerStr == 'mafioso' ? WinnerSide.mafioso : null);

      final tiedRaw = room['tied_player_ids'] as List<dynamic>? ?? const [];
      final tiedIds = tiedRaw.map((e) => e.toString()).toList();

      final timerTotal = (room['timer_seconds'] as num?)?.toInt() ?? 150;
      int remaining = timerTotal;
      bool timerRunning = false;
      if (room['timer_paused_remaining'] != null) {
        remaining = (room['timer_paused_remaining'] as num).toInt();
        timerRunning = false;
      } else if (room['timer_ends_at'] != null) {
        final endsAt = DateTime.tryParse(room['timer_ends_at'].toString());
        if (endsAt != null) {
          remaining = endsAt.difference(DateTime.now().toUtc()).inSeconds;
          if (remaining < 0) remaining = 0;
          timerRunning = remaining > 0;
        }
      }

      state = state.copyWith(
        phase: newPhase,
        hostUserId: room['host_user_id']?.toString(),
        activeCase: caseModel,
        players: mappedPlayers,
        mafiosoCount: (room['mafioso_count'] as num?)?.toInt() ?? 1,
        currentRound: roundNumber,
        totalCluesForGame: (room['total_clues_for_game'] as num?)?.toInt() ?? 3,
        revealedCluesCount:
            (room['revealed_clues_count'] as num?)?.toInt() ?? 0,
        timerTotalSeconds: timerTotal,
        timerRemainingSeconds: remaining,
        timerRunning: timerRunning,
        isTieBreaker: isTieBreaker,
        tiedPlayerIds: tiedIds,
        currentVotes: votesMap,
        lastEliminatedPlayerId: room['last_eliminated_id']?.toString(),
        clearLastEliminated: room['last_eliminated_id'] == null,
        winner: winner,
        clearWinner: winner == null,
        statusBanner: room['status_banner']?.toString(),
        clearStatusBanner: room['status_banner'] == null,
        secretCardError: secretError,
        clearSecretCardError: secretError == null,
        isBusy: false,
      );

      if (timerRunning) {
        _startLocalTickLoop();
      } else {
        _countdownTimer?.cancel();
      }

      if (oldPhase != newPhase) {
        _onPhaseEnteredAudioAndStats(newPhase, winner);
      }

      // If host and all online votes are in, automatically tally!
      if (state.isHost &&
          (newPhase == GamePhase.voting || newPhase == GamePhase.juryVoting)) {
        final expectedVoters = newPhase == GamePhase.juryVoting
            ? state.eligibleJurors.length
            : state.activePlayers.length;
        if (expectedVoters > 0 && votesMap.length >= expectedVoters) {
          await _resolveOnlineVotes();
        }
      }
    } catch (_) {
      state = state.copyWith(isBusy: false);
    }
  }

  // ===========================================================================
  // 3. START GAME / ROLE DISTRIBUTION (role_reveal)
  // ===========================================================================
  Future<void> startGame({CaseModel? explicitCase}) async {
    if (state.players.length < 4 || state.players.length > 8) {
      state = state.copyWith(
        errorMessage: 'اللعبة تحتاج من 4 إلى 8 لاعبين بالظبط.',
      );
      return;
    }

    final chosenCase = explicitCase ??
        state.activeCase ??
        _storage.pickRandomUnplayedCase();

    if (chosenCase == null) {
      state = state.copyWith(errorMessage: 'مفيش قضايا متاحة حالياً.');
      return;
    }

    if (chosenCase.roles.length < state.players.length || chosenCase.clues.isEmpty) {
      state = state.copyWith(
        errorMessage: 'القضية المختارة غير مكتملة لعدد اللاعبين الحالي، اختر قضية أخرى.',
      );
      return;
    }

    _countdownTimer?.cancel();
    _resultRecordedForCurrentGame = false;

    if (state.mode == GameMode.onlineRoom && state.roomId != null) {
      state = state.copyWith(isBusy: true, clearError: true, clearSecretCardError: true);
      try {
        await _supabase.startOrRematchRoom(
          roomId: state.roomId!,
          caseModel: chosenCase,
        );
        await _supabase.broadcastEvent(_roomChannel, 'phase_changed');
        await _syncOnlineRoomFromDb();
        await _sound.play(MafiosoSound.cardFlip);
      } catch (e) {
        state = state.copyWith(
          isBusy: false,
          errorMessage: e.toString().replaceFirst('Exception: ', ''),
        );
      }
      return;
    }

    // Single Phone local role assignment
    final n = state.players.length;
    final mafCount = n <= 5 ? 1 : state.mafiosoCount.clamp(1, 2);
    final shuffledRoles = List<RoleModel>.from(chosenCase.roles)..shuffle(_random);
    final indices = List<int>.generate(n, (i) => i)..shuffle(_random);
    final mafIndices = indices.take(mafCount).toSet();

    final assigned = <PlayerState>[];
    for (var i = 0; i < n; i++) {
      final base = state.players[i];
      assigned.add(
        PlayerState(
          id: base.id,
          name: base.name,
          role: shuffledRoles[i],
          isMafioso: mafIndices.contains(i),
          isReady: false,
          isEliminated: false,
        ),
      );
    }

    // Populate partnerLabel ONLY in 2-mafioso gang mode
    final finalPlayers = assigned.map((p) {
      if (mafCount == 2 && p.isMafioso == true) {
        final partner = assigned.firstWhere(
          (other) => other.id != p.id && other.isMafioso == true,
        );
        return p.copyWith(
          partnerLabel: '${partner.name} — ${partner.role?.job ?? ''}',
        );
      }
      return p;
    }).toList();

    final defaultTimer = _storage.userPrefs.defaultTimerSeconds;
    final totalClues = min(_cluesForPlayerCount(n), chosenCase.clues.length);
    state = state.copyWith(
      phase: GamePhase.roleReveal,
      activeCase: chosenCase,
      players: finalPlayers,
      mafiosoCount: mafCount,
      currentRound: 1,
      totalCluesForGame: totalClues,
      revealedCluesCount: 0,
      timerTotalSeconds: defaultTimer,
      timerRemainingSeconds: defaultTimer,
      timerRunning: false,
      showdownSpeakerIndex: 0,
      isTieBreaker: false,
      tiedPlayerIds: const [],
      currentVotes: const {},
      lastVoteTally: const {},
      personalMarks: const {},
      clearLastEliminated: true,
      clearWinner: true,
      clearStatusBanner: true,
      clearError: true,
    );

    await _sound.play(MafiosoSound.cardFlip);
  }

  Future<void> markPlayerReady(String playerId) async {
    await _sound.play(MafiosoSound.cardFlip);
    if (state.mode == GameMode.onlineRoom && state.roomId != null) {
      await _supabase.setSelfReady(roomId: state.roomId!, isReady: true);
      await _supabase.broadcastEvent(_roomChannel, 'ready_toggled');
      await _syncOnlineRoomFromDb();
      return;
    }

    final updated = state.players
        .map((p) => p.id == playerId ? p.copyWith(isReady: true) : p)
        .toList();
    state = state.copyWith(players: updated);
  }

  // ===========================================================================
  // 4. INTRO -> INVESTIGATION -> TIMER
  // ===========================================================================
  Future<void> proceedToIntro() async {
    if (!state.allPlayersReady) return;
    await _sound.play(MafiosoSound.clueReveal);

    if (state.mode == GameMode.onlineRoom && state.roomId != null) {
      await _supabase.updateRoom(state.roomId!, {'status': 'intro'});
      await _supabase.broadcastEvent(_roomChannel, 'phase_changed');
      await _syncOnlineRoomFromDb();
      return;
    }
    state = state.copyWith(phase: GamePhase.intro);
  }

  Future<void> startInvestigationRound({int? roundNumber}) async {
    final nextRound = roundNumber ?? state.currentRound;
    final maxAvailableClues = state.activeCase != null
        ? min(state.totalCluesForGame, state.activeCase!.clues.length)
        : state.totalCluesForGame;
    final cluesCount = nextRound.clamp(1, max(1, maxAvailableClues)).toInt();
    final duration = _storage.userPrefs.defaultTimerSeconds;

    await _sound.play(MafiosoSound.clueReveal);

    if (state.mode == GameMode.onlineRoom && state.roomId != null) {
      final endsAt = DateTime.now().toUtc().add(Duration(seconds: duration));
      await _supabase.updateRoom(state.roomId!, {
        'status': 'investigation',
        'current_round': nextRound,
        'revealed_clues_count': cluesCount,
        'timer_seconds': duration,
        'timer_ends_at': endsAt.toIso8601String(),
        'timer_paused_remaining': null,
        'is_tie_breaker': false,
        'tied_player_ids': <String>[],
        'status_banner': null,
      });
      await _supabase.broadcastEvent(_roomChannel, 'phase_changed');
      await _syncOnlineRoomFromDb();
      return;
    }

    state = state.copyWith(
      phase: GamePhase.investigation,
      currentRound: nextRound,
      revealedCluesCount: cluesCount,
      timerTotalSeconds: duration,
      timerRemainingSeconds: duration,
      timerRunning: true,
      isTieBreaker: false,
      tiedPlayerIds: const [],
      currentVotes: const {},
      clearStatusBanner: true,
    );
    _startLocalTickLoop();
  }

  void _startLocalTickLoop() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!state.timerRunning) {
        timer.cancel();
        return;
      }
      final next = state.timerRemainingSeconds - 1;
      if (next <= 0) {
        timer.cancel();
        state = state.copyWith(timerRemainingSeconds: 0, timerRunning: false);
        _sound.play(MafiosoSound.timerTick);
      } else {
        state = state.copyWith(timerRemainingSeconds: next);
        if (next <= 10) {
          _sound.play(MafiosoSound.timerTick);
        }
      }
    });
  }

  Future<void> togglePauseTimer() async {
    if (!state.isHost) return;
    await _sound.lightHaptic();

    if (state.timerRunning) {
      _countdownTimer?.cancel();
      state = state.copyWith(timerRunning: false);
      if (state.mode == GameMode.onlineRoom && state.roomId != null) {
        await _supabase.updateRoom(state.roomId!, {
          'timer_paused_remaining': state.timerRemainingSeconds,
          'timer_ends_at': null,
        });
      }
    } else {
      final rem = state.timerRemainingSeconds > 0
          ? state.timerRemainingSeconds
          : 30;
      state = state.copyWith(timerRemainingSeconds: rem, timerRunning: true);
      _startLocalTickLoop();
      if (state.mode == GameMode.onlineRoom && state.roomId != null) {
        final endsAt = DateTime.now().toUtc().add(Duration(seconds: rem));
        await _supabase.updateRoom(state.roomId!, {
          'timer_paused_remaining': null,
          'timer_ends_at': endsAt.toIso8601String(),
        });
      }
    }
  }

  Future<void> addThirtySeconds() async {
    if (!state.isHost) return;
    await _sound.lightHaptic();
    final updatedRem = state.timerRemainingSeconds + 30;
    final updatedTotal = max(state.timerTotalSeconds, updatedRem);
    state = state.copyWith(
      timerRemainingSeconds: updatedRem,
      timerTotalSeconds: updatedTotal,
    );
    if (state.mode == GameMode.onlineRoom && state.roomId != null) {
      if (state.timerRunning) {
        final endsAt = DateTime.now().toUtc().add(Duration(seconds: updatedRem));
        await _supabase.updateRoom(state.roomId!, {
          'timer_seconds': updatedTotal,
          'timer_ends_at': endsAt.toIso8601String(),
        });
      } else {
        await _supabase.updateRoom(state.roomId!, {
          'timer_seconds': updatedTotal,
          'timer_paused_remaining': updatedRem,
        });
      }
    }
  }

  /// Personal suspicion marks (Online Room mode only).
  void cyclePersonalMark(String playerId) {
    if (state.mode != GameMode.onlineRoom) return;
    _sound.lightHaptic();
    final current = state.personalMarks[playerId] ?? SuspicionMark.none;
    final next = current == SuspicionMark.none
        ? SuspicionMark.suspected
        : (current == SuspicionMark.suspected
            ? SuspicionMark.cleared
            : SuspicionMark.none);
    final updated = Map<String, SuspicionMark>.from(state.personalMarks);
    updated[playerId] = next;
    state = state.copyWith(personalMarks: updated);
  }

  // ===========================================================================
  // 5. VOTING & TIE-BREAKER
  // ===========================================================================
  Future<void> proceedToVoting() async {
    _countdownTimer?.cancel();
    await _sound.mediumHaptic();

    if (state.mode == GameMode.onlineRoom && state.roomId != null) {
      await _supabase.updateRoom(state.roomId!, {
        'status': 'voting',
        'timer_ends_at': null,
        'timer_paused_remaining': null,
        'is_tie_breaker': false,
        'tied_player_ids': <String>[],
      });
      return;
    }

    state = state.copyWith(
      phase: GamePhase.voting,
      timerRunning: false,
      isTieBreaker: false,
      tiedPlayerIds: const [],
      currentVotes: const {},
      lastVoteTally: const {},
    );
  }

  /// Casts a vote in either Online mode (Supabase) or Single Phone mode (local).
  /// Strictly enforces voter eligibility, valid target, no self-vote, and no double-vote.
  Future<void> castVote({
    required String voterId,
    required String targetId,
  }) async {
    if (voterId == targetId) return;
    if (state.currentVotes.containsKey(voterId)) return;

    final voter = state.playerById(voterId);
    final target = state.playerById(targetId);
    if (voter == null || target == null) return;
    if (!target.isActive) return;

    if (state.phase == GamePhase.juryVoting) {
      if (!voter.isEligibleJuror) return;
    } else if (state.phase == GamePhase.voting) {
      if (!voter.isActive) return;
      if (state.isTieBreaker &&
          state.tiedPlayerIds.isNotEmpty &&
          !state.tiedPlayerIds.contains(targetId)) {
        return;
      }
    } else {
      return;
    }

    await _sound.play(MafiosoSound.voteCast);

    if (state.mode == GameMode.onlineRoom && state.roomId != null) {
      final phaseKey = state.phase == GamePhase.juryVoting
          ? 'jury_voting'
          : (state.isTieBreaker ? 'tie_breaker' : 'voting');
      try {
        await _supabase.castVote(
          roomId: state.roomId!,
          roundNumber: state.currentRound,
          phase: phaseKey,
          voterPlayerId: voterId,
          targetPlayerId: targetId,
        );
        await _supabase.broadcastEvent(_roomChannel, 'vote_cast');
        await _syncOnlineRoomFromDb();
      } catch (_) {}
      return;
    }

    final updatedVotes = Map<String, String>.from(state.currentVotes);
    updatedVotes[voterId] = targetId;
    state = state.copyWith(currentVotes: updatedVotes);
  }

  /// Single-phone quick group vote (hand-raising): Host directly convicts the top-voted suspect.
  Future<void> eliminateByGroupVote(String targetId) async {
    if (state.mode != GameMode.singlePhone) return;
    final target = state.playerById(targetId);
    if (target == null || !target.isActive) return;

    if (state.phase == GamePhase.juryVoting) {
      final winner = target.isMafioso == true
          ? WinnerSide.innocents
          : WinnerSide.mafioso;
      await _sound.play(MafiosoSound.jailStamp);
      state = state.copyWith(lastEliminatedPlayerId: targetId);
      await _finishGame(winner);
      return;
    }

    await _eliminatePlayer(targetId, {targetId: state.activePlayers.length});
  }

  /// Finalizes voting in Single Phone mode (or direct group tally).
  Future<void> finalizeLocalVotes() async {
    if (state.phase == GamePhase.juryVoting) {
      await _resolveJuryVotes(state.currentVotes);
    } else {
      await _resolveNormalVotes(state.currentVotes);
    }
  }

  Future<void> _resolveOnlineVotes() async {
    if (state.phase == GamePhase.juryVoting) {
      await _resolveJuryVotes(state.currentVotes);
    } else {
      await _resolveNormalVotes(state.currentVotes);
    }
  }

  Map<String, int> _tallyVotes(Map<String, String> votes) {
    final tally = <String, int>{};
    for (final targetId in votes.values) {
      tally[targetId] = (tally[targetId] ?? 0) + 1;
    }
    return tally;
  }

  Future<void> _resolveNormalVotes(Map<String, String> votes) async {
    final tally = _tallyVotes(votes);
    if (tally.isEmpty) return;

    final maxVotes = tally.values.reduce(max);
    final topCandidates = tally.entries
        .where((e) => e.value == maxVotes)
        .map((e) => e.key)
        .toList();

    // Tie-breaker handling
    if (topCandidates.length > 1) {
      if (!state.isTieBreaker) {
        // Trigger automatic 30-second tie-breaker restricted to tied candidates
        await _sound.play(MafiosoSound.clueReveal);
        if (state.mode == GameMode.onlineRoom && state.roomId != null) {
          final endsAt = DateTime.now().toUtc().add(const Duration(seconds: 30));
          await _supabase.updateRoom(state.roomId!, {
            'status': 'voting',
            'is_tie_breaker': true,
            'tied_player_ids': topCandidates,
            'timer_seconds': 30,
            'timer_ends_at': endsAt.toIso8601String(),
            'timer_paused_remaining': null,
            'status_banner': 'تعادل في الأصوات! جولة إعادة سريعة (30 ثانية) بين المتعادلين فقط',
          });
          return;
        }
        state = state.copyWith(
          phase: GamePhase.voting,
          isTieBreaker: true,
          tiedPlayerIds: topCandidates,
          currentVotes: const {},
          lastVoteTally: tally,
          timerTotalSeconds: 30,
          timerRemainingSeconds: 30,
          timerRunning: true,
          statusBanner:
              'تعادل في الأصوات! جولة إعادة سريعة (30 ثانية) بين المتعادلين فقط',
        );
        _startLocalTickLoop();
        return;
      } else {
        // Still tied after tie-breaker in normal round -> No elimination, advance round!
        _countdownTimer?.cancel();
        final nextRound = state.currentRound + 1;
        state = state.copyWith(
          lastVoteTally: tally,
          statusBanner:
              'استمر التعادل! محدش هيتسجن في الجولة دي واللعبة مكملة للجولة الجاية.',
        );
        await startInvestigationRound(roundNumber: nextRound);
        return;
      }
    }

    // Single top suspect -> Jail & Reveal!
    final eliminatedId = topCandidates.first;
    await _eliminatePlayer(eliminatedId, tally);
  }

  // ===========================================================================
  // 6. ELIMINATION REVEAL (JAIL STAMP + IDENTITY REVEAL + WIN CONDITIONS)
  // ===========================================================================
  Future<void> _eliminatePlayer(
    String eliminatedId,
    Map<String, int> tally,
  ) async {
    _countdownTimer?.cancel();
    await _sound.play(MafiosoSound.jailStamp);

    final updatedPlayers = state.players.map((p) {
      if (p.id == eliminatedId) {
        return p.copyWith(
          isEliminated: true,
          eliminatedRound: state.currentRound,
        );
      }
      return p;
    }).toList();

    final eliminated = updatedPlayers.firstWhere((p) => p.id == eliminatedId);
    final activeMafiosos =
        updatedPlayers.where((p) => p.isActive && p.isMafioso == true).length;

    String? banner;
    if (state.mafiosoCount == 2 &&
        eliminated.isMafioso == true &&
        activeMafiosos == 1) {
      banner =
          'قبضتوا على واحد من العصابة! لسه فيه مافيوسو تاني هربان وسطيكم';
    }

    if (state.mode == GameMode.onlineRoom && state.roomId != null) {
      try {
        await _supabase.eliminatePlayerAsHost(
          roomId: state.roomId!,
          targetPlayerId: eliminatedId,
        );
      } catch (_) {}
      return;
    }

    state = state.copyWith(
      phase: GamePhase.eliminationReveal,
      players: updatedPlayers,
      lastEliminatedPlayerId: eliminatedId,
      lastVoteTally: tally,
      isTieBreaker: false,
      tiedPlayerIds: const [],
      timerRunning: false,
      statusBanner: banner,
      clearStatusBanner: banner == null,
    );
  }

  /// Evaluates win / continue / final_showdown rules after elimination_reveal.
  Future<void> continueAfterElimination() async {
    final active = state.activePlayers;
    final activeMafiosos =
        active.where((p) => p.isMafioso == true).length;
    final activeInnocents =
        active.where((p) => p.isMafioso == false).length;

    // 1) All mafiosos caught -> Innocents win immediately!
    if (activeMafiosos == 0) {
      await _finishGame(WinnerSide.innocents);
      return;
    }

    // 2) Exactly 2 active players left (1 Mafioso + 1 Innocent) -> Final Showdown!
    if (active.length == 2 && activeMafiosos == 1 && activeInnocents == 1) {
      await _startFinalShowdown();
      return;
    }

    // 3) Gang mode (2 mafiosos): active mafiosos >= active innocents (e.g. 2 vs 2) -> Mafioso wins!
    if (activeMafiosos >= activeInnocents) {
      await _finishGame(WinnerSide.mafioso);
      return;
    }

    // 4) Otherwise -> Next Investigation round!
    await startInvestigationRound(roundNumber: state.currentRound + 1);
  }

  // ===========================================================================
  // 7. FINAL SHOWDOWN (VS + 60s PLEADING TIMER PER FINALIST)
  // ===========================================================================
  Future<void> _startFinalShowdown() async {
    await _sound.play(MafiosoSound.clueReveal);
    final allCluesCount = state.activeCase?.clues.length ?? state.totalCluesForGame;

    if (state.mode == GameMode.onlineRoom && state.roomId != null) {
      final endsAt = DateTime.now().toUtc().add(const Duration(seconds: 60));
      await _supabase.updateRoom(state.roomId!, {
        'status': 'final_showdown',
        'revealed_clues_count': allCluesCount,
        'timer_seconds': 60,
        'timer_ends_at': endsAt.toIso8601String(),
        'timer_paused_remaining': null,
        'status_banner': 'المواجهة النهائية — 60 ثانية مرافعة لكل متهم',
      });
      return;
    }

    state = state.copyWith(
      phase: GamePhase.finalShowdown,
      revealedCluesCount: allCluesCount,
      showdownSpeakerIndex: 0,
      timerTotalSeconds: 60,
      timerRemainingSeconds: 60,
      timerRunning: true,
      statusBanner: 'المواجهة النهائية — 60 ثانية مرافعة لكل متهم',
    );
    _startLocalTickLoop();
  }

  void switchShowdownSpeaker(int speakerIndex) {
    _sound.lightHaptic();
    state = state.copyWith(
      showdownSpeakerIndex: speakerIndex.clamp(0, 1),
      timerTotalSeconds: 60,
      timerRemainingSeconds: 60,
      timerRunning: true,
    );
    _startLocalTickLoop();
  }

  // ===========================================================================
  // 8. JURY VOTING (JAILED INNOCENTS ONLY DECIDE THE FINALIST)
  // ===========================================================================
  Future<void> proceedToJuryVoting() async {
    _countdownTimer?.cancel();
    await _sound.mediumHaptic();

    if (state.mode == GameMode.onlineRoom && state.roomId != null) {
      await _supabase.updateRoom(state.roomId!, {
        'status': 'jury_voting',
        'timer_ends_at': null,
        'timer_paused_remaining': null,
        'status_banner': 'حكم هيئة المحلفين — الأبرياء المسجونون يحسمون القضية',
      });
      return;
    }

    state = state.copyWith(
      phase: GamePhase.juryVoting,
      timerRunning: false,
      currentVotes: const {},
      lastVoteTally: const {},
      statusBanner: 'حكم هيئة المحلفين — الأبرياء المسجونون يحسمون القضية',
    );
  }

  Future<void> _resolveJuryVotes(Map<String, String> votes) async {
    final tally = _tallyVotes(votes);
    if (tally.isEmpty) return;

    final maxVotes = tally.values.reduce(max);
    final top = tally.entries
        .where((e) => e.value == maxVotes)
        .map((e) => e.key)
        .toList();

    // If jury ties, pick by sudden-death or require revote
    if (top.length > 1) {
      state = state.copyWith(
        currentVotes: const {},
        lastVoteTally: tally,
        statusBanner: 'تعادل في حكم هيئة المحلفين! أعيدوا التصويت لحسم القضية.',
      );
      return;
    }

    final convictedId = top.first;
    final convicted = state.playerById(convictedId);
    final winner = convicted?.isMafioso == true
        ? WinnerSide.innocents
        : WinnerSide.mafioso;

    await _sound.play(MafiosoSound.jailStamp);
    state = state.copyWith(
      lastEliminatedPlayerId: convictedId,
      lastVoteTally: tally,
    );
    await _finishGame(winner);
  }

  // ===========================================================================
  // 9. GAME OVER + STATS + ONE-TAP REMATCH
  // ===========================================================================
  Future<void> _finishGame(WinnerSide winner) async {
    _countdownTimer?.cancel();

    if (state.mode == GameMode.onlineRoom && state.roomId != null) {
      await _supabase.updateRoom(state.roomId!, {
        'status': 'game_over',
        'winner': winner == WinnerSide.innocents ? 'innocents' : 'mafioso',
        'timer_ends_at': null,
        'timer_paused_remaining': null,
      });
      return;
    }

    state = state.copyWith(
      phase: GamePhase.gameOver,
      winner: winner,
      timerRunning: false,
    );
    _onPhaseEnteredAudioAndStats(GamePhase.gameOver, winner);
  }

  void _onPhaseEnteredAudioAndStats(GamePhase phase, WinnerSide? winner) {
    if (phase == GamePhase.gameOver && winner != null) {
      _sound.play(
        winner == WinnerSide.innocents
            ? MafiosoSound.innocentsWin
            : MafiosoSound.mafiosoWin,
      );
      if (!_resultRecordedForCurrentGame) {
        _resultRecordedForCurrentGame = true;
        _stats.recordResult(innocentsWon: winner == WinnerSide.innocents);
        if (state.activeCase != null) {
          _storage.markCasePlayed(state.activeCase!.id);
        }
      }
    } else if (phase == GamePhase.eliminationReveal) {
      _sound.play(MafiosoSound.jailStamp);
    } else if (phase == GamePhase.investigation ||
        phase == GamePhase.finalShowdown) {
      _sound.play(MafiosoSound.clueReveal);
    }
  }

  /// One-Tap Rematch: new unplayed case + fresh random roles with same team/room!
  Future<void> oneTapRematch() async {
    final nextCase = _storage.pickRandomUnplayedCase(
      excludeId: state.activeCase?.id,
    );
    if (nextCase == null) return;
    await startGame(explicitCase: nextCase);
  }

  Future<void> exitToHome() async {
    if (state.mode == GameMode.onlineRoom && state.roomId != null) {
      await _supabase.leaveRoom(state.roomId!);
    }
    _cleanupTimersAndSubscriptions();
    state = const GameState();
  }

  void _cleanupTimersAndSubscriptions() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    _hostTransferTimer?.cancel();
    _hostTransferTimer = null;
    _lobbyFallbackPollTimer?.cancel();
    _lobbyFallbackPollTimer = null;
    _supabase.unsubscribeChannel(_roomChannel);
    _roomChannel = null;
    _onlineUserIds = {};
  }

  @override
  void dispose() {
    _cleanupTimersAndSubscriptions();
    super.dispose();
  }
}

final gameControllerProvider =
    StateNotifierProvider<GameController, GameState>((ref) {
  return GameController(
    ref.watch(storageServiceProvider),
    ref.watch(soundServiceProvider),
    ref.watch(supabaseServiceProvider),
    ref.watch(statsProvider.notifier),
  );
});
