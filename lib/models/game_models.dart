import 'case_model.dart';

enum GameMode {
  singlePhone,
  onlineRoom,
}

enum GamePhase {
  lobby,
  roleReveal,
  intro,
  investigation,
  voting,
  eliminationReveal,
  finalShowdown,
  juryVoting,
  gameOver,
}

extension GamePhaseX on GamePhase {
  String get dbValue {
    switch (this) {
      case GamePhase.lobby:
        return 'lobby';
      case GamePhase.roleReveal:
        return 'role_reveal';
      case GamePhase.intro:
        return 'intro';
      case GamePhase.investigation:
        return 'investigation';
      case GamePhase.voting:
        return 'voting';
      case GamePhase.eliminationReveal:
        return 'elimination_reveal';
      case GamePhase.finalShowdown:
        return 'final_showdown';
      case GamePhase.juryVoting:
        return 'jury_voting';
      case GamePhase.gameOver:
        return 'game_over';
    }
  }

  static GamePhase fromDb(String? value) {
    switch (value) {
      case 'role_reveal':
        return GamePhase.roleReveal;
      case 'intro':
        return GamePhase.intro;
      case 'investigation':
        return GamePhase.investigation;
      case 'voting':
        return GamePhase.voting;
      case 'elimination_reveal':
        return GamePhase.eliminationReveal;
      case 'final_showdown':
        return GamePhase.finalShowdown;
      case 'jury_voting':
        return GamePhase.juryVoting;
      case 'game_over':
        return GamePhase.gameOver;
      case 'lobby':
      default:
        return GamePhase.lobby;
    }
  }
}

enum WinnerSide {
  innocents,
  mafioso,
}

enum SuspicionMark {
  none,
  suspected,
  cleared,
}

class PlayerState {
  final String id;
  final String? userId;
  final String name;
  final RoleModel? role;
  final bool? isMafioso; // Nullable in online mode for other active players
  final bool isReady;
  final bool isEliminated;
  final int? eliminatedRound;
  final String? partnerLabel; // Filled for the local mafioso in 2-mafioso mode

  const PlayerState({
    required this.id,
    this.userId,
    required this.name,
    this.role,
    this.isMafioso,
    this.isReady = false,
    this.isEliminated = false,
    this.eliminatedRound,
    this.partnerLabel,
  });

  bool get isActive => !isEliminated;

  /// Jailed innocents only form the jury (jailed mafioso in gang mode excluded).
  bool get isEligibleJuror => isEliminated && isMafioso == false;

  PlayerState copyWith({
    String? id,
    String? userId,
    String? name,
    RoleModel? role,
    bool? isMafioso,
    bool clearIsMafioso = false,
    bool? isReady,
    bool? isEliminated,
    int? eliminatedRound,
    bool clearEliminatedRound = false,
    String? partnerLabel,
    bool clearPartnerLabel = false,
  }) {
    return PlayerState(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      role: role ?? this.role,
      isMafioso: clearIsMafioso ? null : (isMafioso ?? this.isMafioso),
      isReady: isReady ?? this.isReady,
      isEliminated: isEliminated ?? this.isEliminated,
      eliminatedRound: clearEliminatedRound
          ? null
          : (eliminatedRound ?? this.eliminatedRound),
      partnerLabel:
          clearPartnerLabel ? null : (partnerLabel ?? this.partnerLabel),
    );
  }
}

class GameState {
  final GameMode mode;
  final GamePhase phase;
  final String? roomId;
  final String? roomCode;
  final String? hostUserId;
  final String? localPlayerId;
  final String? localUserId;
  final CaseModel? activeCase;
  final List<PlayerState> players;
  final int mafiosoCount;
  final int currentRound;
  final int totalCluesForGame;
  final int revealedCluesCount;
  final int timerTotalSeconds;
  final int timerRemainingSeconds;
  final bool timerRunning;
  final int showdownSpeakerIndex; // 0 or 1 in final_showdown
  final bool isTieBreaker;
  final List<String> tiedPlayerIds;
  final Map<String, String> currentVotes; // voterId -> targetId
  final Map<String, int> lastVoteTally; // targetId -> count
  final String? lastEliminatedPlayerId;
  final WinnerSide? winner;
  final String? statusBanner;
  final Map<String, SuspicionMark> personalMarks; // Online personal marks
  final bool isBusy;
  final String? errorMessage;
  final String? secretCardError;

  const GameState({
    this.mode = GameMode.singlePhone,
    this.phase = GamePhase.lobby,
    this.roomId,
    this.roomCode,
    this.hostUserId,
    this.localPlayerId,
    this.localUserId,
    this.activeCase,
    this.players = const [],
    this.mafiosoCount = 1,
    this.currentRound = 1,
    this.totalCluesForGame = 3,
    this.revealedCluesCount = 0,
    this.timerTotalSeconds = 150,
    this.timerRemainingSeconds = 150,
    this.timerRunning = false,
    this.showdownSpeakerIndex = 0,
    this.isTieBreaker = false,
    this.tiedPlayerIds = const [],
    this.currentVotes = const {},
    this.lastVoteTally = const {},
    this.lastEliminatedPlayerId,
    this.winner,
    this.statusBanner,
    this.personalMarks = const {},
    this.isBusy = false,
    this.errorMessage,
    this.secretCardError,
  });

  bool get isHost =>
      mode == GameMode.singlePhone ||
      (localUserId != null && localUserId == hostUserId);

  List<PlayerState> get activePlayers =>
      players.where((p) => p.isActive).toList();

  List<PlayerState> get eliminatedPlayers =>
      players.where((p) => p.isEliminated).toList();

  List<PlayerState> get eligibleJurors =>
      players.where((p) => p.isEligibleJuror).toList();

  PlayerState? get localPlayer {
    if (localPlayerId == null) return null;
    for (final p in players) {
      if (p.id == localPlayerId) return p;
    }
    return null;
  }

  PlayerState? playerById(String? id) {
    if (id == null) return null;
    for (final p in players) {
      if (p.id == id) return p;
    }
    return null;
  }

  List<ClueModel> get revealedClues {
    if (activeCase == null) return const [];
    final maxCount = revealedCluesCount.clamp(0, activeCase!.clues.length);
    return activeCase!.clues.take(maxCount).toList();
  }

  bool get allPlayersReady =>
      players.isNotEmpty && players.every((p) => p.isReady);

  GameState copyWith({
    GameMode? mode,
    GamePhase? phase,
    String? roomId,
    bool clearRoomId = false,
    String? roomCode,
    bool clearRoomCode = false,
    String? hostUserId,
    String? localPlayerId,
    String? localUserId,
    CaseModel? activeCase,
    bool clearActiveCase = false,
    List<PlayerState>? players,
    int? mafiosoCount,
    int? currentRound,
    int? totalCluesForGame,
    int? revealedCluesCount,
    int? timerTotalSeconds,
    int? timerRemainingSeconds,
    bool? timerRunning,
    int? showdownSpeakerIndex,
    bool? isTieBreaker,
    List<String>? tiedPlayerIds,
    Map<String, String>? currentVotes,
    Map<String, int>? lastVoteTally,
    String? lastEliminatedPlayerId,
    bool clearLastEliminated = false,
    WinnerSide? winner,
    bool clearWinner = false,
    String? statusBanner,
    bool clearStatusBanner = false,
    Map<String, SuspicionMark>? personalMarks,
    bool? isBusy,
    String? errorMessage,
    bool clearError = false,
    String? secretCardError,
    bool clearSecretCardError = false,
  }) {
    return GameState(
      mode: mode ?? this.mode,
      phase: phase ?? this.phase,
      roomId: clearRoomId ? null : (roomId ?? this.roomId),
      roomCode: clearRoomCode ? null : (roomCode ?? this.roomCode),
      hostUserId: hostUserId ?? this.hostUserId,
      localPlayerId: localPlayerId ?? this.localPlayerId,
      localUserId: localUserId ?? this.localUserId,
      activeCase: clearActiveCase ? null : (activeCase ?? this.activeCase),
      players: players ?? this.players,
      mafiosoCount: mafiosoCount ?? this.mafiosoCount,
      currentRound: currentRound ?? this.currentRound,
      totalCluesForGame: totalCluesForGame ?? this.totalCluesForGame,
      revealedCluesCount: revealedCluesCount ?? this.revealedCluesCount,
      timerTotalSeconds: timerTotalSeconds ?? this.timerTotalSeconds,
      timerRemainingSeconds:
          timerRemainingSeconds ?? this.timerRemainingSeconds,
      timerRunning: timerRunning ?? this.timerRunning,
      showdownSpeakerIndex: showdownSpeakerIndex ?? this.showdownSpeakerIndex,
      isTieBreaker: isTieBreaker ?? this.isTieBreaker,
      tiedPlayerIds: tiedPlayerIds ?? this.tiedPlayerIds,
      currentVotes: currentVotes ?? this.currentVotes,
      lastVoteTally: lastVoteTally ?? this.lastVoteTally,
      lastEliminatedPlayerId: clearLastEliminated
          ? null
          : (lastEliminatedPlayerId ?? this.lastEliminatedPlayerId),
      winner: clearWinner ? null : (winner ?? this.winner),
      statusBanner:
          clearStatusBanner ? null : (statusBanner ?? this.statusBanner),
      personalMarks: personalMarks ?? this.personalMarks,
      isBusy: isBusy ?? this.isBusy,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      secretCardError: clearSecretCardError
          ? null
          : (secretCardError ?? this.secretCardError),
    );
  }
}
