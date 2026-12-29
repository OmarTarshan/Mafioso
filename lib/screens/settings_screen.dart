import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../providers/game_providers.dart';
import '../theme/mafioso_theme.dart';
import '../widgets/noir_widgets.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final p = context.mafioso;
    final prefs = ref.watch(prefsProvider);
    final stats = ref.watch(statsProvider);
    final storage = ref.watch(storageServiceProvider);
    final totalCases = storage.allAvailableCases.length;
    final playedCount = storage.playedCaseIds.length;

    return AmbientScaffold(
      appBar: AppBar(title: const Text('الإعدادات وعن اللعبة')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          const SectionHeader(
            title: 'إحصائيات القضايا',
            accentColor: MafiosoColors.amberStart,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _StatCard(
                label: 'الجولات',
                value: '${stats.gamesPlayed}',
                color: p.cobaltSoftFg,
              ),
              const SizedBox(width: 10),
              _StatCard(
                label: 'الأبرياء',
                value: '${stats.innocentsWins}',
                color: p.emeraldSoftFg,
              ),
              const SizedBox(width: 10),
              _StatCard(
                label: 'المافيوسو',
                value: '${stats.mafiosoWins}',
                color: p.crimsonSoftFg,
              ),
            ],
          ),
          const SizedBox(height: 22),

          const SectionHeader(
            title: 'المظهر والصوتيات',
            accentColor: MafiosoColors.cobaltBright,
          ),
          const SizedBox(height: 12),
          SoftCard(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
            child: Column(
              children: [
                SwitchListTile(
                  value: prefs.isDarkMode,
                  onChanged: (_) =>
                      ref.read(prefsProvider.notifier).toggleTheme(),
                  activeThumbColor: MafiosoColors.cobaltBright,
                  secondary: Icon(
                    prefs.isDarkMode ? LucideIcons.moon : LucideIcons.sun,
                    color: p.cobaltSoftFg,
                  ),
                  title: const Text(
                    'الوضع الليلي (Dark Noir)',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    prefs.isDarkMode ? 'مفعل حالياً' : 'الوضع الفاتح الناعم مفعل',
                    style: TextStyle(color: p.textSecondary, fontSize: 12.5),
                  ),
                ),
                const Divider(),
                SwitchListTile(
                  value: prefs.soundEnabled,
                  onChanged: (_) =>
                      ref.read(prefsProvider.notifier).toggleSound(),
                  activeThumbColor: MafiosoColors.cobaltBright,
                  secondary: Icon(LucideIcons.volume2, color: p.cobaltSoftFg),
                  title: const Text(
                    'المؤثرات الصوتية الهادية',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'أصوات التحقيق، الختم، والمؤقت',
                    style: TextStyle(color: p.textSecondary, fontSize: 12.5),
                  ),
                ),
                const Divider(),
                SwitchListTile(
                  value: prefs.hapticsEnabled,
                  onChanged: (_) =>
                      ref.read(prefsProvider.notifier).toggleHaptics(),
                  activeThumbColor: MafiosoColors.cobaltBright,
                  secondary: Icon(LucideIcons.vibrate, color: p.cobaltSoftFg),
                  title: const Text(
                    'الاهتزاز التفاعلي (Haptics)',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'اهتزاز ناعم عند كشف الدور والتصويت',
                    style: TextStyle(color: p.textSecondary, fontSize: 12.5),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          const SectionHeader(
            title: 'مدة جولة التحقيق',
            accentColor: MafiosoColors.emeraldBright,
          ),
          const SizedBox(height: 12),
          SoftCard(
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [120, 150, 180, 240].map((sec) {
                final selected = prefs.defaultTimerSeconds == sec;
                final mins = sec ~/ 60;
                final rem = sec % 60;
                final label =
                    '${mins.toString().padLeft(2, '0')}:${rem.toString().padLeft(2, '0')}';
                return TactileScale(
                  onTap: () => ref
                      .read(prefsProvider.notifier)
                      .setDefaultTimerSeconds(sec),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      gradient: selected
                          ? const LinearGradient(
                              colors: [
                                MafiosoColors.cobaltStart,
                                MafiosoColors.cobaltEnd,
                              ],
                            )
                          : null,
                      color: selected ? null : p.cardElevated,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        color: selected ? Colors.white : p.textSecondary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 22),

          const SectionHeader(
            title: 'بنك القضايا المحفوظة',
            accentColor: MafiosoColors.crimsonStart,
          ),
          const SizedBox(height: 12),
          SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'لعبت $playedCount من أصل $totalCases قضية محفوظة على الجهاز.',
                  style: TextStyle(
                    color: p.textSecondary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 14),
                TactileButton(
                  label: 'إعادة تصفير القضايا الملعوبة',
                  icon: LucideIcons.rotateCcw,
                  tonal: true,
                  height: 48,
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    await storage.resetPlayedCases();
                    if (!mounted) return;
                    setState(() {});
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text('تم تصفير سجل القضايا الملعوبة بنجاح.'),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: Text(
              'مافيوسو — الإصدار 1.0',
              style: TextStyle(
                color: p.textMuted,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 10),
          const DeveloperSignatureBar(),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.mafioso;
    return Expanded(
      child: SoftCard(
        radius: 22,
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: p.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
