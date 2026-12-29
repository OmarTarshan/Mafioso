import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/case_model.dart';

class UserStats {
  final int gamesPlayed;
  final int innocentsWins;
  final int mafiosoWins;

  const UserStats({
    this.gamesPlayed = 0,
    this.innocentsWins = 0,
    this.mafiosoWins = 0,
  });

  factory UserStats.fromMap(Map<dynamic, dynamic>? map) {
    if (map == null) return const UserStats();
    return UserStats(
      gamesPlayed: (map['games_played'] as num?)?.toInt() ?? 0,
      innocentsWins: (map['innocents_wins'] as num?)?.toInt() ?? 0,
      mafiosoWins: (map['mafioso_wins'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
        'games_played': gamesPlayed,
        'innocents_wins': innocentsWins,
        'mafioso_wins': mafiosoWins,
      };
}

class UserPrefs {
  final bool soundEnabled;
  final bool hapticsEnabled;
  final int defaultTimerSeconds;
  final String lastDisplayName;
  final bool isDarkMode;

  const UserPrefs({
    this.soundEnabled = true,
    this.hapticsEnabled = true,
    this.defaultTimerSeconds = 150,
    this.lastDisplayName = '',
    this.isDarkMode = true,
  });

  factory UserPrefs.fromMap(Map<dynamic, dynamic>? map) {
    if (map == null) return const UserPrefs();
    return UserPrefs(
      soundEnabled: map['sound_enabled'] != false,
      hapticsEnabled: map['haptics_enabled'] != false,
      defaultTimerSeconds: (map['default_timer_seconds'] as num?)?.toInt() ?? 150,
      lastDisplayName: (map['last_display_name'] ?? '').toString(),
      isDarkMode: map['is_dark_mode'] != false,
    );
  }

  Map<String, dynamic> toMap() => {
        'sound_enabled': soundEnabled,
        'haptics_enabled': hapticsEnabled,
        'default_timer_seconds': defaultTimerSeconds,
        'last_display_name': lastDisplayName,
        'is_dark_mode': isDarkMode,
      };

  UserPrefs copyWith({
    bool? soundEnabled,
    bool? hapticsEnabled,
    int? defaultTimerSeconds,
    String? lastDisplayName,
    bool? isDarkMode,
  }) {
    return UserPrefs(
      soundEnabled: soundEnabled ?? this.soundEnabled,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      defaultTimerSeconds: defaultTimerSeconds ?? this.defaultTimerSeconds,
      lastDisplayName: lastDisplayName ?? this.lastDisplayName,
      isDarkMode: isDarkMode ?? this.isDarkMode,
    );
  }
}

class StorageService {
  static const String _boxName = 'mafioso_local_box';
  static const String _keyPlayedCaseIds = 'played_case_ids';
  static const String _keyCachedAiCases = 'cached_ai_cases';
  static const String _keyUserStats = 'user_stats';
  static const String _keyUserPrefs = 'user_prefs';

  late Box<dynamic> _box;
  List<CaseModel> _offlineCases = const [];
  final Random _random = Random();

  Future<void> init() async {
    await Hive.initFlutter();
    _box = await Hive.openBox<dynamic>(_boxName);
    await _loadOfflineCases();
  }

  Future<void> _loadOfflineCases() async {
    try {
      final raw = await rootBundle.loadString('assets/data/offline_cases.json');
      final decoded = jsonDecode(raw) as List<dynamic>;
      _offlineCases = decoded
          .map((e) => CaseModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      _offlineCases = const [];
    }
  }

  List<CaseModel> get offlineCases => _offlineCases;

  List<CaseModel> get cachedAiCases {
    final rawList = _box.get(_keyCachedAiCases) as List<dynamic>? ?? const [];
    final cases = <CaseModel>[];
    for (final item in rawList) {
      if (item is Map) {
        cases.add(CaseModel.fromJson(Map<String, dynamic>.from(item)));
      } else if (item is String) {
        try {
          final map = jsonDecode(item) as Map<String, dynamic>;
          cases.add(CaseModel.fromJson(map));
        } catch (_) {}
      }
    }
    return cases;
  }

  List<CaseModel> get allAvailableCases => [
        ...cachedAiCases,
        ..._offlineCases,
      ];

  List<String> get playedCaseIds {
    final raw = _box.get(_keyPlayedCaseIds) as List<dynamic>? ?? const [];
    return raw.map((e) => e.toString()).toList();
  }

  int get unplayedCount {
    final played = playedCaseIds.toSet();
    return allAvailableCases.where((c) => !played.contains(c.id)).length;
  }

  Future<void> markCasePlayed(String caseId) async {
    final ids = playedCaseIds.toSet()..add(caseId);
    await _box.put(_keyPlayedCaseIds, ids.toList());
  }

  Future<void> resetPlayedCases() async {
    await _box.put(_keyPlayedCaseIds, <String>[]);
  }

  Future<void> saveAiCase(CaseModel aiCase) async {
    final existing = cachedAiCases;
    final filtered = existing.where((c) => c.id != aiCase.id).toList();
    filtered.insert(0, aiCase);
    await _box.put(
      _keyCachedAiCases,
      filtered.map((c) => jsonEncode(c.toJson())).toList(),
    );
  }

  /// Picks a random unplayed case from the bank + cached AI cases.
  /// If all cases were played, gracefully picks from the full pool.
  CaseModel? pickRandomUnplayedCase({String? excludeId}) {
    final pool = allAvailableCases;
    if (pool.isEmpty) return null;

    final played = playedCaseIds.toSet();
    var candidates = pool
        .where((c) => !played.contains(c.id) && c.id != excludeId)
        .toList();

    if (candidates.isEmpty) {
      candidates = pool.where((c) => c.id != excludeId).toList();
    }
    if (candidates.isEmpty) {
      candidates = pool;
    }

    return candidates[_random.nextInt(candidates.length)];
  }

  UserStats get userStats {
    final map = _box.get(_keyUserStats) as Map<dynamic, dynamic>?;
    return UserStats.fromMap(map);
  }

  Future<UserStats> recordGameResult({required bool innocentsWon}) async {
    final current = userStats;
    final updated = UserStats(
      gamesPlayed: current.gamesPlayed + 1,
      innocentsWins: current.innocentsWins + (innocentsWon ? 1 : 0),
      mafiosoWins: current.mafiosoWins + (innocentsWon ? 0 : 1),
    );
    await _box.put(_keyUserStats, updated.toMap());
    return updated;
  }

  UserPrefs get userPrefs {
    final map = _box.get(_keyUserPrefs) as Map<dynamic, dynamic>?;
    return UserPrefs.fromMap(map);
  }

  Future<UserPrefs> saveUserPrefs(UserPrefs prefs) async {
    await _box.put(_keyUserPrefs, prefs.toMap());
    return prefs;
  }
}
