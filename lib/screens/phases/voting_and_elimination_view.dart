import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../models/game_models.dart';
import '../../providers/game_providers.dart';
import '../../theme/mafioso_theme.dart';
import '../../widgets/noir_widgets.dart';

/// Phase 5: Voting & Automatic 30s Tie-Breaker.
/// Supports both Quick Group Vote (hand-raising) and Secret Pass-and-Vote in Single Phone mode.
class VotingView extends ConsumerStatefulWidget {
  const VotingView({super.key});

  @override
  ConsumerState<VotingView> createState() => _VotingViewState();
}

class _VotingViewState extends ConsumerState<VotingView> {
  bool _useQuickGroupVote = true;
  String? _selectedTargetId;

  @override
  Widget build(BuildContext context) {
    final p = context.mafioso;
    final game = ref.watch(gameControllerProvider);
    final controller = ref.read(gameControllerProvider.notifier);
    final activePlayers = game.activePlayers;

    final candidates = game.isTieBreaker && game.tiedPlayerIds.isNotEmpty
        ? activePlayers
            .where((pl) => game.tiedPlayerIds.contains(pl.id))
            .toList()
        : activePlayers;

    // ONLINE ROOM MODE
    if (game.mode == GameMode.onlineRoom) {
      final me = game.localPlayer;
      final alreadyVoted = me != null && game.currentVotes.containsKey(me.id);
      final canVote = me != null && me.isActive && !alreadyVoted;

      return Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 110),
            children: [
              _VotingHeaderCard(
                isTieBreaker: game.isTieBreaker,
                banner: game.statusBanner,
                votedCount: game.currentVotes.length,
                totalVoters: activePlayers.length,
                remainingSeconds:
                    game.isTieBreaker ? game.timerRemainingSeconds : null,
              ),
              const SizedBox(height: 16),
              if (!canVote)
                SoftCard(
                  radius: 24,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(
                        alreadyVoted
                            ? LucideIcons.checkCircle2
                            : LucideIcons.lock,
                        color: alreadyVoted
                            ? p.emeraldSoftFg
                            : p.textMuted,
                        size: 42,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        alreadyVoted
                            ? 'تم تسجيل صوتك بسرية! في انتظار باقي المحققين...'
                            : 'أنت في السجن حالياً — تابع التصويت وانتظر دور هيئة المحلفين.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ...candidates.where((c) => c.id != me.id).map((candidate) {
                  return _SuspectVoteTile(
                    player: candidate,
                    selected: _selectedTargetId == candidate.id,
                    onTap: () =>
                        setState(() => _selectedTargetId = candidate.id),
                  );
                }),
            ],
          ),
          if (canVote)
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
                  label: 'تأكيد التصويت السري',
                  icon: LucideIcons.gavel,
                  onPressed: _selectedTargetId != null
                      ? () async {
                          final target = _selectedTargetId!;
                          setState(() => _selectedTargetId = null);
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

    // SINGLE PHONE MODE (Toggle: Quick Group Vote vs Secret Pass-and-Vote)
    final unvotedPlayers = activePlayers
        .where((pl) => !game.currentVotes.containsKey(pl.id))
        .toList();

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 110),
          children: [
            _VotingHeaderCard(
              isTieBreaker: game.isTieBreaker,
              banner: game.statusBanner,
              votedCount: _useQuickGroupVote
                  ? (_selectedTargetId != null ? activePlayers.length : 0)
                  : game.currentVotes.length,
              totalVoters: activePlayers.length,
              remainingSeconds:
                  game.isTieBreaker ? game.timerRemainingSeconds : null,
            ),
            const SizedBox(height: 12),

            // Mode switcher pill (only if no secret votes have been cast yet)
            if (game.currentVotes.isEmpty) ...[
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: p.cardShadow,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _VoteModePill(
                        label: 'تصويت جماعي سريع',
                        selected: _useQuickGroupVote,
                        onTap: () => setState(() {
                          _useQuickGroupVote = true;
                          _selectedTargetId = null;
                        }),
                      ),
                    ),
                    Expanded(
                      child: _VoteModePill(
                        label: 'تصويت سري بالتمرير',
                        selected: !_useQuickGroupVote,
                        onTap: () => setState(() {
                          _useQuickGroupVote = false;
                          _selectedTargetId = null;
                        }),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],

            if (_useQuickGroupVote) ...[
              const SectionHeader(
                title: 'اختار المشتبه فيه الأعلى أصواتاً',
                subtitle: 'بعد التصويت الجماعي، اختر اللاعب اللي هيدخل السجن',
                accentColor: MafiosoColors.crimsonStart,
              ),
              const SizedBox(height: 12),
              ...candidates.map((c) {
                return _SuspectVoteTile(
                  player: c,
                  selected: _selectedTargetId == c.id,
                  onTap: () => setState(() => _selectedTargetId = c.id),
                );
              }),
            ] else if (unvotedPlayers.isEmpty) ...[
              SoftCard(
                radius: 26,
                padding: const EdgeInsets.all(26),
                child: Column(
                  children: [
                    const Icon(
                      LucideIcons.gavel,
                      color: MafiosoColors.crimson,
                      size: 52,
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'الكل أدلى بصوته!',
                      style:
                          TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'جاهزين نكشف نتيجة التصويت ونشوف مين هيدخل السجن؟',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: p.textSecondary, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.cobaltSoftBg,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Icon(
                      LucideIcons.userCheck,
                      color: p.cobaltSoftFg,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'دور التصويت: ${unvotedPlayers.first.name} (ممنوع التصويت لنفسك)',
                        style: TextStyle(
                          color: p.cobaltSoftFg,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              ...candidates
                  .where((c) => c.id != unvotedPlayers.first.id)
                  .map((c) {
                return _SuspectVoteTile(
                  player: c,
                  selected: _selectedTargetId == c.id,
                  onTap: () => setState(() => _selectedTargetId = c.id),
                );
              }),
            ],
          ],
        ),

        // Floating Bottom Action Dock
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
            child: _useQuickGroupVote
                ? TactileButton(
                    label: 'إصدار قرار السجن وكشف الهوية',
                    icon: LucideIcons.gavel,
                    onPressed: _selectedTargetId != null
                        ? () async {
                            final target = _selectedTargetId!;
                            setState(() => _selectedTargetId = null);
                            await controller.eliminateByGroupVote(target);
                          }
                        : null,
                  )
                : (unvotedPlayers.isEmpty
                    ? TactileButton(
                        label: 'إعلان نتيجة التصويت',
                        icon: LucideIcons.stamp,
                        onPressed: () {
                          setState(() => _selectedTargetId = null);
                          controller.finalizeLocalVotes();
                        },
                      )
                    : TactileButton(
                        label: 'تأكيد صوت ${unvotedPlayers.first.name}',
                        icon: LucideIcons.gavel,
                        onPressed: _selectedTargetId != null
                            ? () async {
                                final voter = unvotedPlayers.first.id;
                                final target = _selectedTargetId!;
                                setState(() => _selectedTargetId = null);
                                await controller.castVote(
                                  voterId: voter,
                                  targetId: target,
                                );
                              }
                            : null,
                      )),
          ),
        ),
      ],
    );
  }
}

class _VoteModePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _VoteModePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.mafioso;
    return TactileScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  colors: [MafiosoColors.cobaltStart, MafiosoColors.cobaltEnd],
                )
              : null,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : p.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VotingHeaderCard extends StatelessWidget {
  final bool isTieBreaker;
  final String? banner;
  final int votedCount;
  final int totalVoters;
  final int? remainingSeconds;

  const _VotingHeaderCard({
    required this.isTieBreaker,
    this.banner,
    required this.votedCount,
    required this.totalVoters,
    this.remainingSeconds,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.mafioso;
    return SoftCard(
      radius: 22,
      color: isTieBreaker ? p.amberSoftBg : p.card,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    isTieBreaker ? LucideIcons.scale : LucideIcons.gavel,
                    color: isTieBreaker ? p.amberSoftFg : MafiosoColors.crimson,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isTieBreaker ? 'جولة إعادة (تعادل!)' : 'التصويت',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: p.cobaltSoftBg,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  'صوّت $votedCount من $totalVoters',
                  style: TextStyle(
                    color: p.cobaltSoftFg,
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
              style: TextStyle(
                color: p.amberSoftFg,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          if (remainingSeconds != null) ...[
            const SizedBox(height: 6),
            Text(
              'الوقت المتبقي: 00:${remainingSeconds!.toString().padLeft(2, '0')}',
              style: TextStyle(
                color: p.textPrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SuspectVoteTile extends StatelessWidget {
  final PlayerState player;
  final bool selected;
  final VoidCallback onTap;

  const _SuspectVoteTile({
    required this.player,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.mafioso;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TactileScale(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.all(14),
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
                size: 50,
                isHighlighted: selected,
                accentColor: selected ? MafiosoColors.crimson : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      player.name,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: p.textPrimary,
                      ),
                    ),
                    Text(
                      player.role?.fullLabel ?? '',
                      maxLines: 2,
                      style: TextStyle(
                        color: p.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected ? LucideIcons.circleCheck : LucideIcons.circle,
                color: selected ? MafiosoColors.crimson : p.textMuted,
                size: 24,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Phase 6: Elimination Reveal — Jail Stamp + Illustrated Portrait + Role Reveal.
class EliminationRevealView extends ConsumerWidget {
  const EliminationRevealView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.mafioso;
    final game = ref.watch(gameControllerProvider);
    final controller = ref.read(gameControllerProvider.notifier);
    final eliminated = game.playerById(game.lastEliminatedPlayerId);

    if (eliminated == null) return const SizedBox.shrink();

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 110),
          children: [
            SoftCard(
              radius: 28,
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const NoirStamp(
                    text: 'في السجن',
                    color: MafiosoColors.crimsonEnd,
                    fontSize: 17,
                  ),
                  const SizedBox(height: 18),
                  SuspectAvatar(
                    name: eliminated.role?.name ?? eliminated.name,
                    job: eliminated.role?.job,
                    avatarKey: eliminated.role?.avatarKey,
                    size: 92,
                    isEliminated: true,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    eliminated.name,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: p.textPrimary,
                    ),
                  ),
                  Text(
                    eliminated.role?.fullLabel ?? '',
                    style: TextStyle(
                      color: p.textSecondary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 20),
                  SolidRoleBanner(
                    isMafioso: eliminated.isMafioso == true,
                  ),
                  if (game.statusBanner != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: p.amberSoftBg,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            LucideIcons.triangleAlert,
                            color: p.amberSoftFg,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              game.statusBanner!,
                              style: TextStyle(
                                color: p.amberSoftFg,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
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
                    label: 'متابعة القضية',
                    icon: LucideIcons.arrowLeft,
                    onPressed: () => controller.continueAfterElimination(),
                  )
                : Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Center(
                      child: Text(
                        'في انتظار القائد للمتابعة...',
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
