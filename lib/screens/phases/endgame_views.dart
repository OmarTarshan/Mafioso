import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../models/game_models.dart';
import '../../providers/game_providers.dart';
import '../../theme/mafioso_theme.dart';
import '../../widgets/noir_widgets.dart';

/// Phase 7: Final Showdown (VS) — Illustrated Finalist Cards + 60s Pleading Timer + All Clues.
class FinalShowdownView extends ConsumerStatefulWidget {
  const FinalShowdownView({super.key});

  @override
  ConsumerState<FinalShowdownView> createState() => _FinalShowdownViewState();
}

class _FinalShowdownViewState extends ConsumerState<FinalShowdownView> {
  int _selectedClueIdx = 0;

  @override
  Widget build(BuildContext context) {
    final p = context.mafioso;
    final game = ref.watch(gameControllerProvider);
    final controller = ref.read(gameControllerProvider.notifier);
    final finalists = game.activePlayers;
    final clues = game.revealedClues;
    if (_selectedClueIdx >= clues.length && clues.isNotEmpty) {
      _selectedClueIdx = clues.length - 1;
    }

    final secs = game.timerRemainingSeconds;
    final formatted = '00:${secs.toString().padLeft(2, '0')}';
    final isLastTen = secs > 0 && secs <= 10;

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 110),
          children: [
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [MafiosoColors.crimsonStart, MafiosoColors.crimsonEnd],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(LucideIcons.swords, color: Colors.white, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'المواجهة النهائية — مرافعة الحسم',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // VS Cards for the 2 Finalists
            if (finalists.length >= 2)
              Row(
                children: [
                  Expanded(
                    child: _FinalistCard(
                      player: finalists[0],
                      isSpeaking: game.showdownSpeakerIndex == 0,
                      onTap: game.isHost
                          ? () => controller.switchShowdownSpeaker(0)
                          : null,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            MafiosoColors.crimsonStart,
                            MafiosoColors.crimsonEnd,
                          ],
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: Text(
                          'VS',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: _FinalistCard(
                      player: finalists[1],
                      isSpeaking: game.showdownSpeakerIndex == 1,
                      onTap: game.isHost
                          ? () => controller.switchShowdownSpeaker(1)
                          : null,
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 14),

            // 60s Pleading Timer Card
            SoftCard(
              radius: 22,
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: isLastTen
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
                        child: Text(
                          formatted,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          finalists.length >= 2
                              ? 'مرافعة: ${finalists[game.showdownSpeakerIndex.clamp(0, 1)].name}'
                              : 'مؤقت المرافعة',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (game.isHost) ...[
                        TactileScale(
                          onTap: () => controller.switchShowdownSpeaker(
                            game.showdownSpeakerIndex == 0 ? 1 : 0,
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: p.cobaltSoftBg,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              'تبديل الدور',
                              style: TextStyle(
                                color: p.cobaltSoftFg,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        TactileScale(
                          onTap: () => controller.togglePauseTimer(),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: p.cardElevated,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              game.timerRunning
                                  ? LucideIcons.pause
                                  : LucideIcons.play,
                              size: 16,
                              color: p.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // All Revealed Clues Combined
            if (clues.isNotEmpty) ...[
              const SectionHeader(
                title: 'كل الأدلة المكشوفة',
                accentColor: MafiosoColors.cobaltBright,
              ),
              const SizedBox(height: 10),
              SoftCard(
                radius: 22,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: List.generate(clues.length, (i) {
                          final selected = i == _selectedClueIdx;
                          return Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: TactileScale(
                              onTap: () => setState(() => _selectedClueIdx = i),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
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
                                  clues[i].title,
                                  style: TextStyle(
                                    color: selected
                                        ? Colors.white
                                        : p.textSecondary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      clues[_selectedClueIdx].text,
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 15,
                        height: 1.65,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),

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
                label: 'تصويت هيئة المحلفين الحاسم',
                icon: LucideIcons.scale,
                onPressed: () => controller.proceedToJuryVoting(),
              ),
            ),
          ),
      ],
    );
  }
}

class _FinalistCard extends StatelessWidget {
  final PlayerState player;
  final bool isSpeaking;
  final VoidCallback? onTap;

  const _FinalistCard({
    required this.player,
    required this.isSpeaking,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.mafioso;
    return TactileScale(
      enabled: onTap != null,
      onTap: onTap,
      child: SoftCard(
        radius: 22,
        padding: const EdgeInsets.all(14),
        accentBorder: isSpeaking
            ? Border.all(color: MafiosoColors.cobaltBright, width: 2)
            : null,
        child: Column(
          children: [
            SuspectAvatar(
              name: player.role?.name ?? player.name,
              job: player.role?.job,
              avatarKey: player.role?.avatarKey,
              size: 62,
              isHighlighted: isSpeaking,
            ),
            const SizedBox(height: 10),
            Text(
              player.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: p.textPrimary,
              ),
            ),
            Text(
              player.role?.fullLabel ?? '',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: p.textSecondary,
                fontSize: 12,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isSpeaking ? p.cobaltSoftBg : p.cardElevated,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                isSpeaking ? 'يترافع الآن' : 'بانتظار الدور',
                style: TextStyle(
                  color: isSpeaking ? p.cobaltSoftFg : p.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Phase 8: Jury Voting — ONLY jailed innocents decide between the 2 finalists.
class JuryVotingView extends ConsumerStatefulWidget {
  const JuryVotingView({super.key});

  @override
  ConsumerState<JuryVotingView> createState() => _JuryVotingViewState();
}

class _JuryVotingViewState extends ConsumerState<JuryVotingView> {
  String? _selectedFinalistId;

  @override
  Widget build(BuildContext context) {
    final p = context.mafioso;
    final game = ref.watch(gameControllerProvider);
    final controller = ref.read(gameControllerProvider.notifier);
    final finalists = game.activePlayers;
    final jurors = game.eligibleJurors;

    // ONLINE ROOM MODE
    if (game.mode == GameMode.onlineRoom) {
      final me = game.localPlayer;
      final isFinalist = me != null && me.isActive;
      final isJuror = me != null && me.isEligibleJuror;
      final alreadyVoted = me != null && game.currentVotes.containsKey(me.id);

      return Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
            children: [
              _JuryHeader(
                votedCount: game.currentVotes.length,
                totalJurors: jurors.length,
                banner: game.statusBanner,
              ),
              const SizedBox(height: 16),
              if (isFinalist)
                SoftCard(
                  radius: 26,
                  padding: const EdgeInsets.all(26),
                  child: Column(
                    children: [
                      Icon(
                        LucideIcons.scale,
                        color: p.amberSoftFg,
                        size: 46,
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'في انتظار حكم هيئة المحلفين',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'الأبرياء المسجونون يصوتون الآن لحسم هوية المافيوسو الحقيقي.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: p.textSecondary,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                )
              else if (!isJuror || alreadyVoted)
                SoftCard(
                  radius: 24,
                  padding: const EdgeInsets.all(22),
                  child: Text(
                    alreadyVoted
                        ? 'تم تسجيل حكمك! في انتظار باقي هيئة المحلفين...'
                        : 'الأبرياء المسجونون فقط هم من يصوتون في هيئة المحلفين.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              else
                ...finalists.map((f) {
                  return _JuryCandidateCard(
                    player: f,
                    selected: _selectedFinalistId == f.id,
                    onTap: () => setState(() => _selectedFinalistId = f.id),
                  );
                }),
            ],
          ),
          if (isJuror && !alreadyVoted)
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
                  label: 'إصدار الحكم النهائي',
                  icon: LucideIcons.gavel,
                  onPressed: _selectedFinalistId != null
                      ? () async {
                          final target = _selectedFinalistId!;
                          setState(() => _selectedFinalistId = null);
                          await controller.castVote(
                            voterId: me.id,
                            targetId: target,
                          );
                        }
                      : null,
                ),
              ),
            ),
        ],
      );
    }

    // SINGLE PHONE MODE — Eligible jailed innocents decide
    final unvotedJurors =
        jurors.where((j) => !game.currentVotes.containsKey(j.id)).toList();

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
          children: [
            _JuryHeader(
              votedCount: game.currentVotes.length,
              totalJurors: jurors.length,
              banner: game.statusBanner,
            ),
            const SizedBox(height: 14),
            if (unvotedJurors.isEmpty)
              SoftCard(
                radius: 26,
                padding: const EdgeInsets.all(26),
                child: Column(
                  children: [
                    Icon(LucideIcons.scale, color: p.amberSoftFg, size: 52),
                    const SizedBox(height: 14),
                    const Text(
                      'هيئة المحلفين حسمت القرار!',
                      style:
                          TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
                    ),
                  ],
                ),
              )
            else ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.amberSoftBg,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Icon(LucideIcons.scale, color: p.amberSoftFg, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'حكم المحلّف البريء: ${unvotedJurors.first.name} — مين المافيوسو؟',
                        style: TextStyle(
                          color: p.amberSoftFg,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              ...finalists.map((f) {
                return _JuryCandidateCard(
                  player: f,
                  selected: _selectedFinalistId == f.id,
                  onTap: () => setState(() => _selectedFinalistId = f.id),
                );
              }),
            ],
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
            child: unvotedJurors.isEmpty
                ? TactileButton(
                    label: 'كشف الحكم النهائي والفائز',
                    icon: LucideIcons.gavel,
                    onPressed: () {
                      setState(() => _selectedFinalistId = null);
                      controller.finalizeLocalVotes();
                    },
                  )
                : TactileButton(
                    label: 'تأكيد حكم ${unvotedJurors.first.name}',
                    icon: LucideIcons.gavel,
                    onPressed: _selectedFinalistId != null
                        ? () async {
                            final target = _selectedFinalistId!;
                            setState(() => _selectedFinalistId = null);
                            await controller.castVote(
                              voterId: unvotedJurors.first.id,
                              targetId: target,
                            );
                          }
                        : null,
                  ),
          ),
        ),
      ],
    );
  }
}

class _JuryHeader extends StatelessWidget {
  final int votedCount;
  final int totalJurors;
  final String? banner;

  const _JuryHeader({
    required this.votedCount,
    required this.totalJurors,
    this.banner,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.mafioso;
    return SoftCard(
      radius: 22,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(LucideIcons.scale, color: p.amberSoftFg, size: 20),
                  const SizedBox(width: 8),
                  const Text(
                    'هيئة المحلفين',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: p.amberSoftBg,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  'صوّت $votedCount من $totalJurors',
                  style: TextStyle(
                    color: p.amberSoftFg,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          if (banner != null) ...[
            const SizedBox(height: 8),
            Text(
              banner!,
              textAlign: TextAlign.center,
              style: TextStyle(color: p.textSecondary, fontSize: 13),
            ),
          ],
        ],
      ),
    );
  }
}

class _JuryCandidateCard extends StatelessWidget {
  final PlayerState player;
  final bool selected;
  final VoidCallback onTap;

  const _JuryCandidateCard({
    required this.player,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.mafioso;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TactileScale(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: selected ? p.crimsonSoftBg : p.card,
            borderRadius: BorderRadius.circular(22),
            border: selected
                ? Border.all(color: MafiosoColors.crimson, width: 2)
                : null,
            boxShadow: p.cardShadow,
          ),
          child: Row(
            children: [
              SuspectAvatar(
                name: player.role?.name ?? player.name,
                job: player.role?.job,
                avatarKey: player.role?.avatarKey,
                size: 56,
                isHighlighted: selected,
                accentColor: selected ? MafiosoColors.crimson : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      player.name,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: p.textPrimary,
                      ),
                    ),
                    Text(
                      player.role?.fullLabel ?? '',
                      maxLines: 2,
                      style: TextStyle(
                        color: p.textSecondary,
                        fontSize: 13.5,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected ? LucideIcons.circleCheck : LucideIcons.circle,
                color: selected ? MafiosoColors.crimson : p.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Phase 9: Game Over — Celebratory Gradient Banner, Secret Case File & One-Tap Rematch.
class GameOverView extends ConsumerWidget {
  const GameOverView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.mafioso;
    final game = ref.watch(gameControllerProvider);
    final controller = ref.read(gameControllerProvider.notifier);
    final innocentsWon = game.winner == WinnerSide.innocents;
    final activeCase = game.activeCase;

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 150),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: innocentsWon
                      ? const [
                          MafiosoColors.emeraldStart,
                          MafiosoColors.emeraldEnd,
                        ]
                      : const [
                          MafiosoColors.crimsonStart,
                          MafiosoColors.crimsonEnd,
                        ],
                ),
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: (innocentsWon
                            ? MafiosoColors.emeraldEnd
                            : MafiosoColors.crimsonEnd)
                        .withValues(alpha: 0.35),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Icon(
                    innocentsWon ? LucideIcons.trophy : LucideIcons.skull,
                    color: Colors.white,
                    size: 48,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    innocentsWon
                        ? 'الأبرياء حلّوا القضية!'
                        : 'المافيوسو هرب بالجريمة!',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    innocentsWon
                        ? 'تحقيق عبقري! قدرتوا تكشفوا المجرم الحقيقي قبل ما يفلت.'
                        : 'خدعة محكمة! المافيوسو قدر يضلّل المحققين ويكسب الجولة.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.92),
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            if (activeCase != null) ...[
              const SectionHeader(
                title: 'ملف القضية: إيه اللي حصل بالظبط؟',
                accentColor: MafiosoColors.cobaltBright,
              ),
              const SizedBox(height: 10),
              SoftCard(
                radius: 24,
                padding: const EdgeInsets.all(18),
                child: Text(
                  activeCase.solutionStory,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 15,
                    height: 1.7,
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],

            const SectionHeader(
              title: 'كشف كل الأدوار',
              accentColor: MafiosoColors.crimsonStart,
            ),
            const SizedBox(height: 10),
            SoftCard(
              radius: 24,
              padding: const EdgeInsets.all(14),
              child: Column(
                children: game.players.map((pl) {
                  final isMaf = pl.isMafioso == true;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        SuspectAvatar(
                          name: pl.role?.name ?? pl.name,
                          job: pl.role?.job,
                          avatarKey: pl.role?.avatarKey,
                          size: 44,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                pl.name,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: p.textPrimary,
                                ),
                              ),
                              Text(
                                pl.role?.fullLabel ?? '',
                                maxLines: 2,
                                style: TextStyle(
                                  color: p.textSecondary,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: isMaf ? p.crimsonSoftBg : p.emeraldSoftBg,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            isMaf ? 'مافيوسو' : 'بريء',
                            style: TextStyle(
                              color: isMaf ? p.crimsonSoftFg : p.emeraldSoftFg,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),

        // Floating Bottom Action Dock (One-Tap Rematch + Home)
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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (game.isHost) ...[
                  TactileButton(
                    label: 'جولة جديدة بنفس التيم والغرفة',
                    icon: LucideIcons.rotateCcw,
                    gradientColors: const [
                      MafiosoColors.cobaltStart,
                      MafiosoColors.cobaltEnd,
                    ],
                    isLoading: game.isBusy,
                    onPressed: () => controller.oneTapRematch(),
                  ),
                  const SizedBox(height: 8),
                ],
                TactileButton(
                  label: 'العودة للشاشة الرئيسية',
                  icon: LucideIcons.house,
                  tonal: true,
                  backgroundColor: p.cardElevated,
                  foregroundColor: p.textPrimary,
                  height: 46,
                  onPressed: () async {
                    await controller.exitToHome();
                    if (context.mounted) {
                      Navigator.of(context).popUntil((r) => r.isFirst);
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
