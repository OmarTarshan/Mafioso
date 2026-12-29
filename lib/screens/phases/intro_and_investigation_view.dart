import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../models/game_models.dart';
import '../../providers/game_providers.dart';
import '../../theme/mafioso_theme.dart';
import '../../widgets/noir_widgets.dart';

/// Phase 3: Intro — Crime briefing & public roster of suspects with illustrated portraits.
class IntroView extends ConsumerWidget {
  const IntroView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.mafioso;
    final game = ref.watch(gameControllerProvider);
    final controller = ref.read(gameControllerProvider.notifier);
    final activeCase = game.activeCase;

    if (activeCase == null) return const SizedBox.shrink();

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 110),
          children: [
            SoftCard(
              radius: 26,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const NoirStamp(
                        text: 'ملف القضية',
                        color: MafiosoColors.crimsonEnd,
                      ),
                      if (activeCase.isAiGenerated)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: p.cobaltSoftBg,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                LucideIcons.sparkles,
                                size: 13,
                                color: p.cobaltSoftFg,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'قضية جديدة',
                                style: TextStyle(
                                  color: p.cobaltSoftFg,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    activeCase.title,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: p.crimsonSoftBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          LucideIcons.userX,
                          color: p.crimsonSoftFg,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'الضحية: ${activeCase.victim}',
                            style: TextStyle(
                              color: p.crimsonSoftFg,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    activeCase.crimeSummary,
                    style: TextStyle(
                      color: p.textSecondary,
                      fontSize: 15,
                      height: 1.65,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const SectionHeader(
              title: 'المشتبه بهم الحاضرون',
              subtitle: 'كل لاعب يعلن اسمه وشغلانته فقط',
              accentColor: MafiosoColors.cobaltBright,
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: game.players.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.96,
              ),
              itemBuilder: (context, i) {
                final pl = game.players[i];
                return SoftCard(
                  radius: 22,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SuspectAvatar(
                        name: pl.role?.name ?? pl.name,
                        job: pl.role?.job,
                        avatarKey: pl.role?.avatarKey,
                        size: 54,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        pl.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: p.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        pl.role?.fullLabel ?? '',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: p.cobaltSoftFg,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 12,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(28),
              boxShadow: p.dockShadow,
            ),
            child: game.isHost
                ? TactileButton(
                    label: 'اكشف الدليل الأول',
                    icon: LucideIcons.search,
                    gradientColors: const [
                      MafiosoColors.cobaltStart,
                      MafiosoColors.cobaltEnd,
                    ],
                    onPressed: () =>
                        controller.startInvestigationRound(roundNumber: 1),
                  )
                : Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Center(
                      child: Text(
                        'في انتظار القائد لكشف الدليل الأول...',
                        style: TextStyle(
                          color: p.cobaltSoftFg,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

/// Phase 4: Investigation — Zero-Truncation Compact Timer + Interactive Clue Tabs
/// + Illustrated Suspect Grid + Floating Bottom Action Dock.
class InvestigationView extends ConsumerStatefulWidget {
  const InvestigationView({super.key});

  @override
  ConsumerState<InvestigationView> createState() => _InvestigationViewState();
}

class _InvestigationViewState extends ConsumerState<InvestigationView> {
  int _selectedClueTab = 0;

  @override
  Widget build(BuildContext context) {
    final p = context.mafioso;
    final game = ref.watch(gameControllerProvider);
    final controller = ref.read(gameControllerProvider.notifier);
    final revealed = game.revealedClues;
    if (_selectedClueTab >= revealed.length && revealed.isNotEmpty) {
      _selectedClueTab = revealed.length - 1;
    }

    final mins = game.timerRemainingSeconds ~/ 60;
    final secs = game.timerRemainingSeconds % 60;
    final formattedTime =
        '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    final progress = game.timerTotalSeconds > 0
        ? (game.timerRemainingSeconds / game.timerTotalSeconds).clamp(0.0, 1.0)
        : 0.0;
    final isLastTenSeconds =
        game.timerRemainingSeconds > 0 && game.timerRemainingSeconds <= 10;

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
          children: [
            if (game.statusBanner != null) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.amberSoftBg,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  game.statusBanner!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: p.amberSoftFg,
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                  ),
                ),
              ),
            ],

            // Zero-Truncation Compact Timer Card (Time Pill + Circular Pause + Compact +30ث)
            SoftCard(
              radius: 24,
              padding: const EdgeInsets.all(16),
              color: isLastTenSeconds ? p.crimsonSoftBg : p.card,
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: isLastTenSeconds
                                ? const [
                                    MafiosoColors.crimsonStart,
                                    MafiosoColors.crimsonEnd,
                                  ]
                                : const [
                                    MafiosoColors.cobaltStart,
                                    MafiosoColors.cobaltEnd,
                                  ],
                          ),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              LucideIcons.clock,
                              color: Colors.white,
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              formattedTime,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          game.timerRemainingSeconds == 0
                              ? 'انتهى وقت التحقيق'
                              : 'وقت المناقشة',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: p.textSecondary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (game.isHost) ...[
                        TactileScale(
                          onTap: () => controller.addThirtySeconds(),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: p.cobaltSoftBg,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              '+30ث',
                              style: TextStyle(
                                color: p.cobaltSoftFg,
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TactileScale(
                          onTap: () => controller.togglePauseTimer(),
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: p.cardElevated,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              game.timerRunning
                                  ? LucideIcons.pause
                                  : LucideIcons.play,
                              size: 17,
                              color: p.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 7,
                      backgroundColor: p.cardElevated,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isLastTenSeconds
                            ? MafiosoColors.crimson
                            : MafiosoColors.cobaltBright,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Interactive Clue Card with Pill Tabs
            if (revealed.isNotEmpty) ...[
              const SectionHeader(
                title: 'الأدلة المكشوفة',
                accentColor: MafiosoColors.cobaltBright,
              ),
              const SizedBox(height: 10),
              SoftCard(
                radius: 24,
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: List.generate(revealed.length, (i) {
                          final selected = i == _selectedClueTab;
                          return Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: TactileScale(
                              onTap: () => setState(() => _selectedClueTab = i),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 7,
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
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  revealed[i].title,
                                  style: TextStyle(
                                    color: selected
                                        ? Colors.white
                                        : p.textSecondary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                    const SizedBox(height: 14),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: Text(
                        revealed[_selectedClueTab].text,
                        key: ValueKey('clue_$_selectedClueTab'),
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          height: 1.7,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Suspects Section with Vertical Accent Pill
            SectionHeader(
              title: 'المشتبه بهم',
              subtitle: game.mode == GameMode.onlineRoom
                  ? 'اضغط على أي كارت لوضع علامة شك شخصية'
                  : 'ناقش الأدلة وحدد مين كلامه مش منطقي',
              accentColor: MafiosoColors.crimsonStart,
            ),
            const SizedBox(height: 12),

            // 2-Column Soft Rounded Suspect Grid (No Text Truncation!)
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: game.players.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.86,
              ),
              itemBuilder: (context, i) {
                final pl = game.players[i];
                final mark = game.personalMarks[pl.id] ?? SuspicionMark.none;

                return TactileScale(
                  enabled: game.mode == GameMode.onlineRoom && pl.isActive,
                  onTap: () => controller.cyclePersonalMark(pl.id),
                  child: SoftCard(
                    radius: 22,
                    padding: const EdgeInsets.all(14),
                    accentBorder: pl.isEliminated
                        ? Border.all(
                            color: MafiosoColors.crimson.withValues(alpha: 0.5),
                            width: 1.5,
                          )
                        : (mark == SuspicionMark.suspected
                            ? Border.all(color: MafiosoColors.amber, width: 1.8)
                            : (mark == SuspicionMark.cleared
                                ? Border.all(
                                    color: MafiosoColors.emerald,
                                    width: 1.8,
                                  )
                                : null)),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SuspectAvatar(
                              name: pl.role?.name ?? pl.name,
                              job: pl.role?.job,
                              avatarKey: pl.role?.avatarKey,
                              size: 56,
                              isEliminated: pl.isEliminated,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              pl.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: pl.isEliminated
                                    ? p.textMuted
                                    : p.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              pl.role?.fullLabel ?? '',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: p.textSecondary,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                height: 1.3,
                              ),
                            ),
                            const SizedBox(height: 8),
                            if (pl.isActive)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: mark == SuspicionMark.suspected
                                      ? p.amberSoftBg
                                      : (mark == SuspicionMark.cleared
                                          ? p.cobaltSoftBg
                                          : p.emeraldSoftBg),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  mark == SuspicionMark.suspected
                                      ? 'شاكك فيه'
                                      : (mark == SuspicionMark.cleared
                                          ? 'مستبعد'
                                          : 'نشط'),
                                  style: TextStyle(
                                    color: mark == SuspicionMark.suspected
                                        ? p.amberSoftFg
                                        : (mark == SuspicionMark.cleared
                                            ? p.cobaltSoftFg
                                            : p.emeraldSoftFg),
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        if (pl.isEliminated)
                          const Positioned(
                            top: 18,
                            child: NoirStamp(
                              text: 'في السجن',
                              color: MafiosoColors.crimsonEnd,
                              fontSize: 12,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),

        // Floating Rounded Bottom Action Dock («بدء التصويت» alone, wide & clean!)
        if (game.isHost)
          Positioned(
            left: 16,
            right: 16,
            bottom: 12,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(28),
                boxShadow: p.dockShadow,
              ),
              child: TactileButton(
                label: 'بدء التصويت',
                icon: LucideIcons.gavel,
                onPressed: () => controller.proceedToVoting(),
              ),
            ),
          ),
      ],
    );
  }
}
