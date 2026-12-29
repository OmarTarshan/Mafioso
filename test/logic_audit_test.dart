import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:mafioso/models/case_model.dart';
import 'package:mafioso/models/game_models.dart';
import 'package:mafioso/providers/game_providers.dart';
import 'package:mafioso/services/qr_card_service.dart';
import 'package:mafioso/services/sound_service.dart';
import 'package:mafioso/services/storage_service.dart';
import 'package:mafioso/services/supabase_service.dart';

class _FakeStorageService extends StorageService {
  final List<CaseModel> _cases;
  final Set<String> _played = {};
  UserStats _stats = const UserStats();
  UserPrefs _prefs = const UserPrefs();

  _FakeStorageService(this._cases);

  @override
  List<CaseModel> get offlineCases => _cases;

  @override
  List<CaseModel> get cachedAiCases => const [];

  @override
  List<CaseModel> get allAvailableCases => _cases;

  @override
  List<String> get playedCaseIds => _played.toList();

  @override
  Future<void> markCasePlayed(String caseId) async => _played.add(caseId);

  @override
  Future<void> resetPlayedCases() async => _played.clear();

  @override
  CaseModel? pickRandomUnplayedCase({String? excludeId}) {
    final candidates = _cases
        .where((c) => !_played.contains(c.id) && c.id != excludeId)
        .toList();
    return candidates.isNotEmpty ? candidates.first : _cases.first;
  }

  @override
  UserStats get userStats => _stats;

  @override
  Future<UserStats> recordGameResult({required bool innocentsWon}) async {
    _stats = UserStats(
      gamesPlayed: _stats.gamesPlayed + 1,
      innocentsWins: _stats.innocentsWins + (innocentsWon ? 1 : 0),
      mafiosoWins: _stats.mafiosoWins + (innocentsWon ? 0 : 1),
    );
    return _stats;
  }

  @override
  UserPrefs get userPrefs => _prefs;

  @override
  Future<UserPrefs> saveUserPrefs(UserPrefs prefs) async {
    _prefs = prefs;
    return _prefs;
  }
}

class _FakeSoundService extends SoundService {
  @override
  Future<void> play(MafiosoSound sound, {bool haptic = true}) async {}

  @override
  Future<void> lightHaptic() async {}

  @override
  Future<void> mediumHaptic() async {}

  @override
  Future<void> heavyHaptic() async {}
}

CaseModel _sampleCase(String id) {
  return CaseModel(
    id: id,
    title: 'جريمة فيلا المعادي ($id)',
    crimeSummary: 'اختفى عقد ألماس نادر وقت العشاء والفاعل لسه جوه الفيلا.',
    victim: 'شكري بيه المنشاوي',
    roles: List.generate(
      8,
      (i) => RoleModel(
        id: 'role_${i + 1}',
        name: 'شخصية ${i + 1}',
        job: 'شغلانة ${i + 1}',
        stance: 'موقف الشخصية رقم ${i + 1} في القضية.',
        avatarKey: RoleModel.validAvatarKeys[i % RoleModel.validAvatarKeys.length],
      ),
    ),
    clues: List.generate(
      5,
      (i) => ClueModel(
        order: i + 1,
        title: 'دليل 0${i + 1}',
        text: 'نص الدليل رقم ${i + 1} القابل للربط بأكثر من مشتبه فيه.',
      ),
    ),
    solutionStory: 'القصة الحقيقية الكاملة لحل القضية.',
  );
}

void main() {
  late _FakeStorageService storage;
  late _FakeSoundService sound;
  late SupabaseService supabase;
  late StatsNotifier stats;
  late GameController controller;

  setUp(() {
    storage = _FakeStorageService([_sampleCase('c1'), _sampleCase('c2')]);
    sound = _FakeSoundService();
    supabase = SupabaseService();
    stats = StatsNotifier(storage);
    controller = GameController(storage, sound, supabase, stats);
    controller.startSinglePhoneLobby();
  });

  tearDown(() {
    controller.dispose();
  });

  test('Lobby dynamic players (4-8), empty fallback & duplicate disambiguation', () {
    controller.setSinglePhonePlayers(['أحمد', 'أحمد', '', 'سارة', 'عمر', 'كريم']);
    expect(controller.state.players.length, 6);
    expect(controller.state.players[0].name, 'أحمد');
    expect(controller.state.players[1].name, 'أحمد (2)');
    expect(controller.state.players[2].name, 'اللاعب 3');

    // 6 players unlocks 2 mafiosos
    controller.setMafiosoCount(2);
    expect(controller.state.mafiosoCount, 2);

    // Dropping to 5 players automatically locks back to 1 mafioso
    controller.setSinglePhonePlayers(['أحمد', 'سارة', 'عمر', 'كريم', 'ندى']);
    expect(controller.state.players.length, 5);
    expect(controller.state.mafiosoCount, 1);
  });

  test('Role assignment assigns unique roles & partner ONLY in 2-mafioso mode', () async {
    controller.setSinglePhonePlayers(['عمر', 'سارة', 'كريم', 'ندى', 'طارق', 'هبة']);
    controller.setMafiosoCount(2);
    await controller.startGame();

    expect(controller.state.phase, GamePhase.roleReveal);
    final roleIds = controller.state.players.map((p) => p.role!.id).toSet();
    expect(roleIds.length, 6); // Zero duplicate roles!

    final mafiosos =
        controller.state.players.where((p) => p.isMafioso == true).toList();
    final innocents =
        controller.state.players.where((p) => p.isMafioso == false).toList();
    expect(mafiosos.length, 2);
    expect(innocents.length, 4);
    expect(mafiosos[0].partnerLabel, isNotNull);
    expect(mafiosos[1].partnerLabel, isNotNull);
    expect(innocents.every((i) => i.partnerLabel == null), isTrue);
  });

  test('Clues count never overflows even in late rounds', () async {
    controller.setSinglePhonePlayers(['أحمد', 'سارة', 'عمر', 'كريم']);
    await controller.startGame();
    for (final p in controller.state.players) {
      await controller.markPlayerReady(p.id);
    }
    await controller.proceedToIntro();
    await controller.startInvestigationRound(roundNumber: 10);
    expect(controller.state.revealedCluesCount, lessThanOrEqualTo(3));
    expect(controller.state.revealedClues.length, 3);
  });

  test('Voting rejects self-vote, double-vote & handles tie-breaker cleanly', () async {
    controller.setSinglePhonePlayers(['أحمد', 'سارة', 'عمر', 'كريم']);
    await controller.startGame();
    for (final p in controller.state.players) {
      await controller.markPlayerReady(p.id);
    }
    await controller.proceedToIntro();
    await controller.startInvestigationRound(roundNumber: 1);
    await controller.proceedToVoting();

    final p0 = controller.state.players[0].id;
    final p1 = controller.state.players[1].id;
    final p2 = controller.state.players[2].id;
    final p3 = controller.state.players[3].id;

    // Self-vote rejected
    await controller.castVote(voterId: p0, targetId: p0);
    expect(controller.state.currentVotes.containsKey(p0), isFalse);

    // 2 vs 2 Tie
    await controller.castVote(voterId: p0, targetId: p1);
    // Double-vote rejected
    await controller.castVote(voterId: p0, targetId: p2);
    expect(controller.state.currentVotes[p0], p1);

    await controller.castVote(voterId: p1, targetId: p0);
    await controller.castVote(voterId: p2, targetId: p1);
    await controller.castVote(voterId: p3, targetId: p0);

    await controller.finalizeLocalVotes();
    expect(controller.state.isTieBreaker, isTrue);
    expect(controller.state.tiedPlayerIds.toSet(), {p0, p1});

    // Vote for non-tied candidate p2 during tie-breaker must be rejected
    await controller.castVote(voterId: p3, targetId: p2);
    expect(controller.state.currentVotes.containsKey(p3), isFalse);
  });

  test('Full 4-player game -> Final Showdown -> Jury Voting -> Rematch reset', () async {
    controller.setSinglePhonePlayers(['أحمد', 'سارة', 'عمر', 'كريم']);
    await controller.startGame();
    for (final p in controller.state.players) {
      await controller.markPlayerReady(p.id);
    }
    await controller.proceedToIntro();
    await controller.startInvestigationRound(roundNumber: 1);
    await controller.proceedToVoting();

    // Eliminate two innocents to reach Final Showdown (1 mafioso + 1 innocent)
    final innocents =
        controller.state.players.where((p) => p.isMafioso == false).toList();
    final mafioso =
        controller.state.players.firstWhere((p) => p.isMafioso == true);

    await controller.eliminateByGroupVote(innocents[0].id);
    expect(controller.state.phase, GamePhase.eliminationReveal);
    await controller.continueAfterElimination();
    expect(controller.state.phase, GamePhase.investigation);

    await controller.proceedToVoting();
    await controller.eliminateByGroupVote(innocents[1].id);
    await controller.continueAfterElimination();
    expect(controller.state.phase, GamePhase.finalShowdown);

    // Move to Jury Voting — ONLY jailed innocents (innocents[0], innocents[1]) can vote
    await controller.proceedToJuryVoting();
    expect(controller.state.eligibleJurors.length, 2);

    // Finalist trying to vote in jury phase must be rejected
    await controller.castVote(voterId: mafioso.id, targetId: innocents[2].id);
    expect(controller.state.currentVotes.isEmpty, isTrue);

    // Both jailed innocents convict the mafioso -> Innocents Win!
    await controller.castVote(voterId: innocents[0].id, targetId: mafioso.id);
    await controller.castVote(voterId: innocents[1].id, targetId: mafioso.id);
    await controller.finalizeLocalVotes();
    expect(controller.state.phase, GamePhase.gameOver);
    expect(controller.state.winner, WinnerSide.innocents);

    // One-Tap Rematch resets everything and picks a new case
    final oldCaseId = controller.state.activeCase!.id;
    await controller.oneTapRematch();
    expect(controller.state.phase, GamePhase.roleReveal);
    expect(controller.state.activeCase!.id, isNot(oldCaseId));
    expect(controller.state.eliminatedPlayers, isEmpty);
    expect(controller.state.currentVotes, isEmpty);
  });

  test('QR Online URL UTF-8 Arabic round-trip decode matches exact JSON contract', () {
    final player = PlayerState(
      id: 'p_1',
      name: 'عمر',
      role: RoleModel(
        id: 'role_1',
        name: 'الأسطى محمود',
        job: 'نجار',
        stance: 'كان بيصلح دواليب الفيلا الأسبوع اللي فات.',
        avatarKey: 'male_craftsman',
      ),
      isMafioso: true,
      partnerLabel: 'سارة — محاسبة',
    );

    final url = QrCardService.buildOnlineCardUrl(
      player: player,
      caseTitle: 'جريمة فيلا المعادي',
      partnerLabel: player.partnerLabel,
    );
    final encoded = url.replaceFirst(QrCardService.cardBaseUrl, '');
    final padded = base64Url.normalize(encoded);
    final decoded =
        jsonDecode(utf8.decode(base64Url.decode(padded))) as Map<String, dynamic>;

    expect(decoded['n'], 'عمر');
    expect(decoded['r'], 'الأسطى محمود — نجار');
    expect(decoded['c'], 'جريمة فيلا المعادي');
    expect(decoded['m'], true);
    expect(decoded['p'], 'سارة — محاسبة');
  });

  test('Strict Gender/Avatar Validation: 0 mismatches across all 160 roles in offline_cases.json', () {
    final file = File('assets/data/offline_cases.json');
    expect(file.existsSync(), isTrue);
    final rawCases = jsonDecode(file.readAsStringSync()) as List<dynamic>;
    expect(rawCases.length, 20);

    var totalRoles = 0;
    for (final rawCase in rawCases) {
      final c = CaseModel.fromJson(Map<String, dynamic>.from(rawCase as Map));
      expect(c.roles.length, 8);
      for (final r in c.roles) {
        totalRoles++;
        if (r.gender == 'female') {
          expect(
            r.avatarKey.startsWith('female_'),
            isTrue,
            reason: 'Female role ${r.name} (${r.job}) got ${r.avatarKey}',
          );
        } else {
          expect(
            r.avatarKey.startsWith('male_'),
            isTrue,
            reason: 'Male role ${r.name} (${r.job}) got ${r.avatarKey}',
          );
        }
      }
    }
    expect(totalRoles, 160);

    // Explicit regression checks from real-device QA
    final omKarim = RoleModel.resolveAvatarKey(
      name: 'أم كريم',
      job: 'ميكب أرتيست',
      rawKey: 'male_suit', // Even if bad rawKey arrives, must override to female_*!
    );
    expect(omKarim.startsWith('female_'), isTrue);

    final moamen = RoleModel.resolveAvatarKey(
      name: 'مؤمن',
      job: 'عازف جيتار',
      rawKey: null,
    );
    expect(moamen.startsWith('male_'), isTrue);
    expect(moamen, isNot('male_suit'));
  });
}
