import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'providers/game_providers.dart';
import 'screens/splash_screen.dart';
import 'services/sound_service.dart';
import 'services/storage_service.dart';
import 'services/supabase_service.dart';
import 'theme/mafioso_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  final storageService = StorageService();
  await storageService.init();

  final soundService = SoundService();
  final prefs = storageService.userPrefs;
  await soundService.init(
    soundEnabled: prefs.soundEnabled,
    hapticsEnabled: prefs.hapticsEnabled,
  );

  final supabaseService = SupabaseService();
  await supabaseService.init();

  runApp(
    ProviderScope(
      overrides: [
        storageServiceProvider.overrideWithValue(storageService),
        soundServiceProvider.overrideWithValue(soundService),
        supabaseServiceProvider.overrideWithValue(supabaseService),
      ],
      child: const MafiosoApp(),
    ),
  );
}

class MafiosoApp extends ConsumerWidget {
  const MafiosoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(prefsProvider.select((p) => p.isDarkMode));
    SystemChrome.setSystemUIOverlayStyle(
      MafiosoTheme.overlayStyleFor(isDark: isDark),
    );

    return MaterialApp(
      title: 'مافيوسو',
      debugShowCheckedModeBanner: false,
      theme: MafiosoTheme.buildTheme(isDark: false),
      darkTheme: MafiosoTheme.buildTheme(isDark: true),
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      locale: const Locale('ar', 'EG'),
      supportedLocales: const [
        Locale('ar', 'EG'),
        Locale('ar'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const SplashScreen(),
    );
  }
}
