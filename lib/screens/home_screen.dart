import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../providers/game_providers.dart';
import '../services/sound_service.dart';
import '../theme/mafioso_theme.dart';
import '../widgets/noir_sheets.dart';
import '../widgets/noir_widgets.dart';
import 'game_flow_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _openOnlineSheet(BuildContext context, WidgetRef ref) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _OnlineRoomSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.mafioso;
    final prefs = ref.watch(prefsProvider);
    final stats = ref.watch(statsProvider);
    final storage = ref.watch(storageServiceProvider);
    final sound = ref.read(soundServiceProvider);

    final totalCases = storage.allAvailableCases.length;
    final unplayed = storage.unplayedCount;

    return AmbientScaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        children: [
          // Thamra-style Top Header: Brand right, Sound + Moon/Sun toggles left
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: p.cardShadow,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Image.asset(
                    'assets/icon/app_icon.png',
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'مافيوسو',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: p.textPrimary,
                        height: 1.1,
                      ),
                    ),
                    Text(
                      'مين اللي عملها؟',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: p.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              CircularGlassIconButton(
                icon: prefs.soundEnabled
                    ? LucideIcons.volume2
                    : LucideIcons.volumeX,
                iconColor:
                    prefs.soundEnabled ? p.cobaltSoftFg : p.textMuted,
                tooltip: prefs.soundEnabled ? 'كتم الصوت' : 'تشغيل الصوت',
                onTap: () => ref.read(prefsProvider.notifier).toggleSound(),
              ),
              const SizedBox(width: 8),
              CircularGlassIconButton(
                icon: prefs.isDarkMode ? LucideIcons.sun : LucideIcons.moon,
                iconColor: prefs.isDarkMode
                    ? MafiosoColors.amberText
                    : MafiosoColors.cobalt,
                tooltip: prefs.isDarkMode ? 'الوضع الفاتح' : 'الوضع الليلي',
                onTap: () => ref.read(prefsProvider.notifier).toggleTheme(),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Live Compact Stats Card (Thamra «تقدم اليوم» inspired — replaces empty folder!)
          SoftCard(
            radius: 26,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 4,
                          height: 18,
                          decoration: BoxDecoration(
                            color: MafiosoColors.emeraldBright,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'سجل التحقيقات',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: p.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: p.emeraldSoftBg,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        '$unplayed من $totalCases قضية جاهزة',
                        style: TextStyle(
                          color: p.emeraldSoftFg,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _MiniStatBox(
                      label: 'الجولات',
                      value: '${stats.gamesPlayed}',
                      bg: p.cobaltSoftBg,
                      fg: p.cobaltSoftFg,
                    ),
                    const SizedBox(width: 10),
                    _MiniStatBox(
                      label: 'فوز الأبرياء',
                      value: '${stats.innocentsWins}',
                      bg: p.emeraldSoftBg,
                      fg: p.emeraldSoftFg,
                    ),
                    const SizedBox(width: 10),
                    _MiniStatBox(
                      label: 'فوز المافيوسو',
                      value: '${stats.mafiosoWins}',
                      bg: p.crimsonSoftBg,
                      fg: p.crimsonSoftFg,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          const SectionHeader(
            title: 'اختر وضع اللعب',
            subtitle: 'ابدأ قضية جديدة أونلاين أو في قعدة واحدة',
            accentColor: MafiosoColors.crimsonStart,
          ),
          const SizedBox(height: 12),

          // Mode Card 1: Online Room (Crimson Gradient Icon)
          _ThamraModeCard(
            title: 'غرفة أونلاين',
            subtitle: 'العب مع صحابك من موبايلاتهم بكود أو مسح QR',
            icon: LucideIcons.radio,
            gradientColors: const [
              MafiosoColors.crimsonStart,
              MafiosoColors.crimsonEnd,
            ],
            onTap: () {
              sound.play(MafiosoSound.cardFlip);
              _openOnlineSheet(context, ref);
            },
          ),
          const SizedBox(height: 12),

          // Mode Card 2: Single Phone (Cobalt Gradient Icon)
          _ThamraModeCard(
            title: 'موبايل واحد',
            subtitle: 'العبوا سوا على جهاز واحد ببطاقات QR هجينة',
            icon: LucideIcons.smartphone,
            gradientColors: const [
              MafiosoColors.cobaltStart,
              MafiosoColors.cobaltEnd,
            ],
            onTap: () {
              sound.play(MafiosoSound.cardFlip);
              ref.read(gameControllerProvider.notifier).startSinglePhoneLobby();
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const GameFlowScreen()),
              );
            },
          ),
          const SizedBox(height: 16),

          // Balanced Bottom Row: «طريقة اللعب» & «الإعدادات» (Zero Truncation!)
          Row(
            children: [
              Expanded(
                child: TactileButton(
                  label: 'طريقة اللعب',
                  icon: LucideIcons.bookOpen,
                  tonal: true,
                  backgroundColor: p.card,
                  foregroundColor: p.textPrimary,
                  height: 50,
                  radius: 20,
                  onPressed: () => showHowToPlaySheet(context),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TactileButton(
                  label: 'الإعدادات',
                  icon: LucideIcons.settings,
                  tonal: true,
                  backgroundColor: p.card,
                  foregroundColor: p.textPrimary,
                  height: 50,
                  radius: 20,
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const SettingsScreen(),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Classy Interactive Developer Card (Zero Emoji!)
          const DeveloperSignatureBar(),
        ],
      ),
    );
  }
}

class _OnlineRoomSheet extends ConsumerStatefulWidget {
  const _OnlineRoomSheet();

  @override
  ConsumerState<_OnlineRoomSheet> createState() => _OnlineRoomSheetState();
}

class _OnlineRoomSheetState extends ConsumerState<_OnlineRoomSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _codeController;
  bool _isJoinTab = false;
  bool _loading = false;
  String? _localError;

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(prefsProvider);
    _nameController = TextEditingController(text: prefs.lastDisplayName);
    _codeController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) return;
    final supabase = ref.read(supabaseServiceProvider);
    final name = _nameController.text.trim();
    if (name.length < 2) {
      setState(() => _localError = 'اكتب اسمك الأول (حرفين على الأقل).');
      return;
    }

    final cleanCode =
        _codeController.text.replaceAll(RegExp(r'\s+'), '').toUpperCase();
    if (_isJoinTab && cleanCode.length != 6) {
      setState(() => _localError = 'كود الغرفة لازم يكون 6 حروف أو أرقام.');
      return;
    }

    if (!supabase.isAvailable) {
      setState(
        () => _localError =
            'الغرف الأونلاين غير متصلة حالياً. تقدر تلعب فوراً في وضع «موبايل واحد» أوفلاين!',
      );
      return;
    }

    setState(() {
      _loading = true;
      _localError = null;
    });

    await ref.read(prefsProvider.notifier).setLastDisplayName(name);
    final controller = ref.read(gameControllerProvider.notifier);
    final ok = _isJoinTab
        ? await controller.joinOnlineRoom(cleanCode, name)
        : await controller.createOnlineRoom(name);

    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const GameFlowScreen()),
      );
    } else {
      final err = ref.read(gameControllerProvider).errorMessage;
      setState(() {
        _loading = false;
        _localError = err ?? 'تعذر الدخول للغرفة، جرب مرة تانية.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.mafioso;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionHeader(
                title: 'غرفة أونلاين',
                subtitle: 'العب مع صحابك من موبايلاتهم في الوقت الفعلي',
                accentColor: MafiosoColors.crimsonStart,
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: p.cardElevated,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _PillTab(
                        label: 'إنشاء غرفة',
                        selected: !_isJoinTab,
                        color: MafiosoColors.crimson,
                        onTap: () => setState(() {
                          _isJoinTab = false;
                          _localError = null;
                        }),
                      ),
                    ),
                    Expanded(
                      child: _PillTab(
                        label: 'انضمام بكود',
                        selected: _isJoinTab,
                        color: MafiosoColors.cobalt,
                        onTap: () => setState(() {
                          _isJoinTab = true;
                          _localError = null;
                        }),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _nameController,
                textInputAction:
                    _isJoinTab ? TextInputAction.next : TextInputAction.done,
                decoration: const InputDecoration(
                  hintText: 'اكتب اسمك في اللعبة...',
                  prefixIcon: Icon(LucideIcons.user, size: 19),
                ),
              ),
              if (_isJoinTab) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _codeController,
                        textCapitalization: TextCapitalization.characters,
                        maxLength: 6,
                        decoration: const InputDecoration(
                          counterText: '',
                          hintText: 'كود الغرفة (6 رموز)',
                          prefixIcon: Icon(LucideIcons.keyRound, size: 19),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    CircularGlassIconButton(
                      icon: LucideIcons.scanLine,
                      iconColor: p.cobaltSoftFg,
                      tooltip: 'مسح QR الغرفة',
                      onTap: () async {
                        final scanned = await showRoomQrScannerSheet(context);
                        if (scanned != null && scanned.isNotEmpty && mounted) {
                          _codeController.text = scanned;
                        }
                      },
                    ),
                  ],
                ),
              ],
              if (_localError != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: p.crimsonSoftBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    _localError!,
                    style: TextStyle(
                      color: p.crimsonSoftFg,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              TactileButton(
                label: _isJoinTab ? 'انضمام للغرفة' : 'إنشاء الغرفة الآن',
                icon: _isJoinTab ? LucideIcons.arrowLeft : LucideIcons.sparkles,
                gradientColors: _isJoinTab
                    ? const [MafiosoColors.cobaltStart, MafiosoColors.cobaltEnd]
                    : const [
                        MafiosoColors.crimsonStart,
                        MafiosoColors.crimsonEnd,
                      ],
                isLoading: _loading,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PillTab extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _PillTab({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.mafioso;
    return TactileScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : p.textSecondary,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniStatBox extends StatelessWidget {
  final String label;
  final String value;
  final Color bg;
  final Color fg;

  const _MiniStatBox({
    required this.label,
    required this.value,
    required this.bg,
    required this.fg,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: fg,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: fg.withValues(alpha: 0.9),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThamraModeCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> gradientColors;
  final VoidCallback onTap;

  const _ThamraModeCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradientColors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.mafioso;
    return TactileScale(
      onTap: onTap,
      child: SoftCard(
        radius: 26,
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: gradientColors,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: gradientColors.last.withValues(alpha: 0.32),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Icon(icon, color: Colors.white, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 2,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: p.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: p.cardElevated,
                shape: BoxShape.circle,
              ),
              child: Icon(
                LucideIcons.chevronLeft,
                color: p.textSecondary,
                size: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
