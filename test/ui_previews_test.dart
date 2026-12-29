import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafioso/models/case_model.dart';
import 'package:mafioso/models/game_models.dart';
import 'package:mafioso/providers/game_providers.dart';
import 'package:mafioso/screens/game_flow_screen.dart';
import 'package:mafioso/screens/home_screen.dart';
import 'package:mafioso/services/sound_service.dart';
import 'package:mafioso/services/storage_service.dart';
import 'package:mafioso/services/supabase_service.dart';
import 'package:mafioso/theme/mafioso_theme.dart';

class _PreviewStorage extends StorageService {
  final List<CaseModel> _cases;
  UserPrefs _prefs;
  _PreviewStorage(this._cases, {bool isDark = true})
      : _prefs = UserPrefs(isDarkMode: isDark);

  @override
  List<CaseModel> get offlineCases => _cases;
  @override
  List<CaseModel> get cachedAiCases => const [];
  @override
  List<CaseModel> get allAvailableCases => _cases;
  @override
  List<String> get playedCaseIds => const ['offline_case_01', 'offline_case_02'];
  @override
  UserStats get userStats =>
      const UserStats(gamesPlayed: 12, innocentsWins: 8, mafiosoWins: 4);
  @override
  UserPrefs get userPrefs => _prefs;
  @override
  Future<UserPrefs> saveUserPrefs(UserPrefs prefs) async {
    _prefs = prefs;
    return prefs;
  }
}

class _SilentSound extends SoundService {
  @override
  Future<void> play(MafiosoSound sound, {bool haptic = true}) async {}
  @override
  Future<void> lightHaptic() async {}
  @override
  Future<void> mediumHaptic() async {}
  @override
  Future<void> heavyHaptic() async {}
}

class _FixedGameController extends GameController {
  _FixedGameController(
    super.storage,
    super.sound,
    super.supabase,
    super.stats,
    GameState initial,
  ) {
    state = initial;
  }
}

Future<void> _loadReadableArabicFont() async {
  GoogleFonts.config.allowRuntimeFetching = false;
  const candidates = [
    r'C:\Windows\Fonts\tahoma.ttf',
    r'C:\Windows\Fonts\segoeui.ttf',
    r'C:\Windows\Fonts\arial.ttf',
  ];
  for (final path in candidates) {
    final file = File(path);
    if (file.existsSync()) {
      final bytes = await file.readAsBytes();
      final loader = FontLoader('Cairo')
        ..addFont(Future.value(ByteData.view(bytes.buffer)));
      await loader.load();
      final fallback = FontLoader('Roboto')
        ..addFont(Future.value(ByteData.view(bytes.buffer)));
      await fallback.load();
      break;
    }
  }
  // Load MaterialIcons and Lucide icon fonts so preview screenshots show real vector icons
  try {
    final matBytes = await rootBundle.load('fonts/MaterialIcons-Regular.otf');
    final matLoader = FontLoader('MaterialIcons')
      ..addFont(Future.value(matBytes));
    await matLoader.load();
  } catch (_) {}
  try {
    final lucideBytes = await rootBundle
        .load('packages/lucide_icons_flutter/assets/lucide.ttf');
    final lucideLoader = FontLoader('packages/lucide_icons_flutter/Lucide')
      ..addFont(Future.value(lucideBytes));
    await lucideLoader.load();
  } catch (_) {}
}

CaseModel _demoCase() => CaseModel(
      id: 'offline_case_01',
      title: 'جريمة فيلا المعادي',
      crimeSummary:
          'اختفى عقد ألماس نادر من خزنة رجل الأعمال شكري بيه في فيلا المعادي بعد انقطاع النور ربع ساعة وقت العشاء.',
      victim: 'شكري بيه المنشاوي (صاحب الفيلا)',
      roles: [
        RoleModel(
          id: 'r1',
          name: 'الأسطى محمود',
          job: 'نجار',
          stance:
              'كان بيصلّح دواليب الدور التاني الأسبوع اللي فات، وكان بينه وبين شكري بيه خلاف على باقي الحساب.',
          avatarKey: 'male_craftsman',
        ),
        RoleModel(
          id: 'r2',
          name: 'مدام سعاد',
          job: 'مدبرة المنزل',
          stance: 'شغالة في الفيلا من 12 سنة وعارفة كل مداخل البيت.',
          avatarKey: 'female_homemaker',
        ),
        RoleModel(
          id: 'r3',
          name: 'كريم',
          job: 'محامي العيلة',
          stance: 'جيه يراجع الوصية الجديدة وفضل في المكتب لوحده نص ساعة.',
          avatarKey: 'male_suit',
        ),
        RoleModel(
          id: 'r4',
          name: 'د. نهى',
          job: 'طبيبة العيلة',
          stance: 'كانت بتتابع ضغط شكري بيه وبتدخل أوضة النوم من غير استئذان.',
          avatarKey: 'female_doctor',
        ),
        RoleModel(
          id: 'r5',
          name: 'ياسمين',
          job: 'مصممة مجوهرات',
          stance: 'كانت معزومة عشان تقيّم العقد وكانت مهتمة بتفاصيل الخزنة.',
          avatarKey: 'female_designer',
        ),
        RoleModel(
          id: 'r6',
          name: 'عم حسنين',
          job: 'سواق العيلة',
          stance: 'وصل كل الضيوف وشاف مين نزل الجنينة قبل ما النور يقطع.',
          avatarKey: 'male_elder',
        ),
      ],
      clues: [
        ClueModel(
          order: 1,
          title: 'دليل 01',
          text:
              'الخزنة اتفتحت من غير أي كسر أو خدش في القفل، كأن اللي فتحها كان عارف النظام كويس أو جهّز لها قبلها.',
        ),
        ClueModel(
          order: 2,
          title: 'دليل 02',
          text:
              'فيه أثر تراب خفيف من الجنينة الخلفية قدام باب المكتب رغم إن الكل قال إنه ما خرجش من الصالون.',
        ),
        ClueModel(
          order: 3,
          title: 'دليل 03',
          text:
              'لوحة الكهرباء العمومية اتفصلت يدوي قبل العشاء بدقيقتين بس، واترجعت تاني بسرعة غير طبيعية.',
        ),
      ],
      solutionStory:
          'الجاني استغل معرفته بتوقيت العشاء وفصل لوحة الكهرباء لدقايق عشان يخلق ارتباك في الصالون، وبعدها تسلل للمكتب وفتح الخزنة بهدوء وخد العقد ورجع وسط الضيوف كأن مفيش حاجة حصلت.',
    );

List<PlayerState> _demoPlayers(CaseModel c) => [
      PlayerState(
        id: 'p1',
        name: 'عمر',
        role: c.roles[0],
        isMafioso: true,
        isReady: true,
        partnerLabel: 'سارة — مصممة مجوهرات',
      ),
      PlayerState(
        id: 'p2',
        name: 'ندى',
        role: c.roles[1],
        isMafioso: false,
        isReady: true,
      ),
      PlayerState(
        id: 'p3',
        name: 'كريم',
        role: c.roles[2],
        isMafioso: false,
        isReady: true,
        isEliminated: true,
        eliminatedRound: 1,
      ),
      PlayerState(
        id: 'p4',
        name: 'نهى',
        role: c.roles[3],
        isMafioso: false,
        isReady: true,
      ),
      PlayerState(
        id: 'p5',
        name: 'سارة',
        role: c.roles[4],
        isMafioso: true,
        isReady: false,
        partnerLabel: 'عمر — نجار',
      ),
      PlayerState(
        id: 'p6',
        name: 'طارق',
        role: c.roles[5],
        isMafioso: false,
        isReady: false,
      ),
    ];

Future<void> _renderScreen(
  WidgetTester tester, {
  required Widget home,
  required GameState gameState,
  required String goldenFile,
  bool isDark = true,
}) async {
  final c = _demoCase();
  final storage = _PreviewStorage([c], isDark: isDark);
  final sound = _SilentSound();
  final supabase = SupabaseService();
  final stats = StatsNotifier(storage);

  tester.view.physicalSize = const Size(390 * 2, 844 * 2);
  tester.view.devicePixelRatio = 2.0;

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        storageServiceProvider.overrideWithValue(storage),
        soundServiceProvider.overrideWithValue(sound),
        supabaseServiceProvider.overrideWithValue(supabase),
        gameControllerProvider.overrideWith(
          (_) => _FixedGameController(storage, sound, supabase, stats, gameState),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: MafiosoTheme.buildTheme(isDark: false, useGoogleFonts: false),
        darkTheme: MafiosoTheme.buildTheme(isDark: true, useGoogleFonts: false),
        themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
        locale: const Locale('ar', 'EG'),
        supportedLocales: const [Locale('ar', 'EG'), Locale('ar')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
        home: home,
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
  await tester.runAsync(() async {
    final ctx = tester.element(find.byType(MaterialApp));
    await precacheImage(const AssetImage('assets/icon/app_icon.png'), ctx);
  });
  await tester.pump(const Duration(milliseconds: 100));
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('previews/$goldenFile'),
  );
}

void main() {
  setUpAll(() async {
    await _loadReadableArabicFont();
  });

  final c = _demoCase();
  final players = _demoPlayers(c);

  testWidgets('01 Home Screen Dark Noir', (tester) async {
    await _renderScreen(
      tester,
      home: const HomeScreen(),
      gameState: const GameState(),
      goldenFile: '01_home_dark.png',
      isDark: true,
    );
  });

  testWidgets('02 Home Screen Soft Light', (tester) async {
    await _renderScreen(
      tester,
      home: const HomeScreen(),
      gameState: const GameState(),
      goldenFile: '02_home_light.png',
      isDark: false,
    );
  });

  testWidgets('03 Lobby Screen 6 Players & 2 Mafioso', (tester) async {
    await _renderScreen(
      tester,
      home: const GameFlowScreen(),
      gameState: GameState(
        mode: GameMode.singlePhone,
        phase: GamePhase.lobby,
        players: players,
        mafiosoCount: 2,
        activeCase: c,
      ),
      goldenFile: '03_lobby.png',
    );
  });

  testWidgets('04 Secret Role Card Screen', (tester) async {
    await _renderScreen(
      tester,
      home: const GameFlowScreen(),
      gameState: GameState(
        mode: GameMode.onlineRoom,
        phase: GamePhase.roleReveal,
        localPlayerId: 'p1',
        localUserId: 'u1',
        hostUserId: 'u1',
        players: players,
        mafiosoCount: 2,
        activeCase: c,
      ),
      goldenFile: '04_secret_card.png',
    );
  });

  testWidgets('05 Investigation Screen', (tester) async {
    await _renderScreen(
      tester,
      home: const GameFlowScreen(),
      gameState: GameState(
        mode: GameMode.singlePhone,
        phase: GamePhase.investigation,
        players: players,
        activeCase: c,
        currentRound: 2,
        totalCluesForGame: 3,
        revealedCluesCount: 2,
        timerTotalSeconds: 150,
        timerRemainingSeconds: 118,
        timerRunning: true,
      ),
      goldenFile: '05_investigation.png',
    );
  });

  testWidgets('06 Voting Screen', (tester) async {
    await _renderScreen(
      tester,
      home: const GameFlowScreen(),
      gameState: GameState(
        mode: GameMode.singlePhone,
        phase: GamePhase.voting,
        players: players,
        activeCase: c,
        currentRound: 2,
      ),
      goldenFile: '06_voting.png',
    );
  });

  testWidgets('07 Elimination Reveal Screen', (tester) async {
    await _renderScreen(
      tester,
      home: const GameFlowScreen(),
      gameState: GameState(
        mode: GameMode.singlePhone,
        phase: GamePhase.eliminationReveal,
        players: players,
        activeCase: c,
        lastEliminatedPlayerId: 'p1',
        statusBanner:
            'قبضتوا على واحد من العصابة! لسه فيه مافيوسو تاني هربان وسطيكم',
      ),
      goldenFile: '07_elimination.png',
    );
  });

  testWidgets('08 Final Showdown VS Screen', (tester) async {
    final showdownPlayers = [
      players[0].copyWith(isEliminated: false),
      players[1].copyWith(isEliminated: false),
      players[2].copyWith(isEliminated: true),
      players[3].copyWith(isEliminated: true),
    ];
    await _renderScreen(
      tester,
      home: const GameFlowScreen(),
      gameState: GameState(
        mode: GameMode.singlePhone,
        phase: GamePhase.finalShowdown,
        players: showdownPlayers,
        activeCase: c,
        revealedCluesCount: 3,
        timerTotalSeconds: 60,
        timerRemainingSeconds: 47,
        showdownSpeakerIndex: 0,
      ),
      goldenFile: '08_final_showdown.png',
    );
  });

  testWidgets('09 Game Over & Case File Screen', (tester) async {
    await _renderScreen(
      tester,
      home: const GameFlowScreen(),
      gameState: GameState(
        mode: GameMode.singlePhone,
        phase: GamePhase.gameOver,
        players: players,
        activeCase: c,
        winner: WinnerSide.innocents,
      ),
      goldenFile: '09_game_over.png',
    );
  });
}
