import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../models/game_models.dart';
import '../../providers/game_providers.dart';
import '../../services/sound_service.dart';
import '../../theme/mafioso_theme.dart';
import '../../widgets/noir_sheets.dart';
import '../../widgets/noir_widgets.dart';

class RoleRevealView extends ConsumerStatefulWidget {
  const RoleRevealView({super.key});

  @override
  ConsumerState<RoleRevealView> createState() => _RoleRevealViewState();
}

class _RoleRevealViewState extends ConsumerState<RoleRevealView> {
  bool _hideRoleOnly = false;

  Future<void> _openSamePhoneRevealSheet(
    BuildContext context,
    PlayerState player,
  ) async {
    final sound = ref.read(soundServiceProvider);
    final controller = ref.read(gameControllerProvider.notifier);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        bool isHoldingReveal = false;
        bool hasSeenCard = player.isReady;
        bool hideRole = false;

        return StatefulBuilder(
          builder: (context, setModalState) {
            final p = context.mafioso;
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              LucideIcons.folderLock,
                              color: MafiosoColors.crimson,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'ملف ${player.name} السري',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        if (isHoldingReveal)
                          CircularGlassIconButton(
                            icon: hideRole ? LucideIcons.eye : LucideIcons.eyeOff,
                            tooltip: 'إخفاء الدور فقط',
                            onTap: () =>
                                setModalState(() => hideRole = !hideRole),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: isHoldingReveal
                          ? SecretDossierCard(
                              key: const ValueKey('revealed'),
                              player: player,
                              hideRoleOnly: hideRole,
                              onToggleHideRole: () =>
                                  setModalState(() => hideRole = !hideRole),
                            )
                          : SoftCard(
                              key: const ValueKey('locked'),
                              radius: 26,
                              padding: const EdgeInsets.symmetric(
                                vertical: 32,
                                horizontal: 20,
                              ),
                              child: Column(
                                children: [
                                  const NoirStamp(
                                    text: 'سري للغاية',
                                    color: MafiosoColors.crimsonEnd,
                                  ),
                                  const SizedBox(height: 18),
                                  Icon(
                                    LucideIcons.shieldAlert,
                                    color: p.cobaltSoftFg,
                                    size: 42,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'اتأكد إن محدش باصص في الشاشة غير ${player.name}',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'اضغط مطوّلاً على الزر تحت لكشف ملفك السري، وهيتقفل تلقائياً أول ما ترفع صباعك.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: p.textSecondary,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                    const SizedBox(height: 16),
                    HoldToRevealButton(
                      onRevealedStart: () {
                        sound.play(MafiosoSound.cardFlip, haptic: false);
                        setModalState(() {
                          isHoldingReveal = true;
                          hasSeenCard = true;
                        });
                      },
                      onRevealedEnd: () {
                        setModalState(() => isHoldingReveal = false);
                      },
                    ),
                    const SizedBox(height: 12),
                    TactileButton(
                      label: 'فهمت الدور — جاهز',
                      icon: LucideIcons.check,
                      gradientColors: const [
                        MafiosoColors.emeraldStart,
                        MafiosoColors.emeraldEnd,
                      ],
                      onPressed: hasSeenCard
                          ? () {
                              controller.markPlayerReady(player.id);
                              Navigator.of(ctx).pop();
                            }
                          : null,
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.mafioso;
    final game = ref.watch(gameControllerProvider);
    final controller = ref.read(gameControllerProvider.notifier);
    final readyCount = game.players.where((pl) => pl.isReady).length;

    // Online Room Mode: direct personal secret dossier card (NEVER show fake "بريء" on error!)
    if (game.mode == GameMode.onlineRoom) {
      final me = game.localPlayer;
      final missingSecretData = me == null ||
          me.isMafioso == null ||
          (me.role?.stance ?? '').trim().isEmpty;

      if (game.secretCardError != null || missingSecretData) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SoftCard(
              radius: 26,
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    game.secretCardError != null
                        ? LucideIcons.triangleAlert
                        : LucideIcons.loaderCircle,
                    color: game.secretCardError != null
                        ? MafiosoColors.crimson
                        : p.cobaltSoftFg,
                    size: 42,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    game.secretCardError ?? 'جاري تحميل بطاقتك السرية...',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TactileButton(
                    label: 'إعادة المحاولة',
                    icon: LucideIcons.rotateCcw,
                    gradientColors: const [
                      MafiosoColors.cobaltStart,
                      MafiosoColors.cobaltEnd,
                    ],
                    isLoading: game.isBusy,
                    onPressed: () => controller.retryLoadSecretCard(),
                  ),
                ],
              ),
            ),
          ),
        );
      }

      return Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 110),
            children: [
              SecretDossierCard(
                player: me,
                hideRoleOnly: _hideRoleOnly,
                onToggleHideRole: () =>
                    setState(() => _hideRoleOnly = !_hideRoleOnly),
              ),
              const SizedBox(height: 14),
              SoftCard(
                radius: 20,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'اللاعبون الجاهزون',
                      style: TextStyle(
                        color: p.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: p.emeraldSoftBg,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        '$readyCount من ${game.players.length}',
                        style: TextStyle(
                          color: p.emeraldSoftFg,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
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
              child: !me.isReady
                  ? TactileButton(
                      label: 'فهمت الدور / جاهز',
                      icon: LucideIcons.checkCircle2,
                      gradientColors: const [
                        MafiosoColors.emeraldStart,
                        MafiosoColors.emeraldEnd,
                      ],
                      onPressed: () => controller.markPlayerReady(me.id),
                    )
                  : game.isHost
                      ? TactileButton(
                          label: game.allPlayersReady
                              ? 'ابدأ التعارف وإعلان الجريمة'
                              : 'في انتظار باقي اللاعبين ($readyCount/${game.players.length})',
                          icon: LucideIcons.arrowLeft,
                          onPressed: game.allPlayersReady
                              ? () => controller.proceedToIntro()
                              : null,
                        )
                      : Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                LucideIcons.checkCircle2,
                                color: p.emeraldSoftFg,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'أنت جاهز! في انتظار باقي المحققين...',
                                style: TextStyle(
                                  color: p.emeraldSoftFg,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
            ),
          ),
        ],
      );
    }

    // Single Phone Mode: Pass & Play + Hybrid QR
    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 110),
          children: [
            SectionHeader(
              title: 'توزيع البطاقات السرية',
              subtitle:
                  'امسح الـ QR أو اكشف على نفس الموبايل ($readyCount من ${game.players.length} جاهز)',
              accentColor: MafiosoColors.crimsonStart,
            ),
            const SizedBox(height: 14),
            ...game.players.map((player) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SoftCard(
                  radius: 24,
                  padding: const EdgeInsets.all(16),
                  accentBorder: player.isReady
                      ? Border.all(
                          color: MafiosoColors.emeraldBright.withValues(alpha: 0.6),
                          width: 1.5,
                        )
                      : null,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          SuspectAvatar(
                            name: player.name,
                            avatarKey: player.role?.avatarKey,
                            size: 46,
                            accentColor: player.isReady
                                ? MafiosoColors.emeraldBright
                                : MafiosoColors.cobaltBright,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              player.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                                color: p.textPrimary,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: player.isReady
                                  ? p.emeraldSoftBg
                                  : p.cardElevated,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              player.isReady ? 'جاهز ✓' : 'لم يُكشف',
                              style: TextStyle(
                                color: player.isReady
                                    ? p.emeraldSoftFg
                                    : p.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TactileButton(
                              label: 'كود الدور (QR)',
                              icon: LucideIcons.qrCode,
                              tonal: true,
                              height: 44,
                              onPressed: () async {
                                await showHybridQrBottomSheet(
                                  context,
                                  player: player,
                                  caseTitle: game.activeCase?.title ?? 'مافيوسو',
                                );
                                controller.markPlayerReady(player.id);
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TactileButton(
                              label: 'كشف على الموبايل',
                              icon: LucideIcons.fingerprint,
                              tonal: true,
                              backgroundColor: p.cardElevated,
                              foregroundColor: p.textPrimary,
                              height: 44,
                              onPressed: () =>
                                  _openSamePhoneRevealSheet(context, player),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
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
            child: TactileButton(
              label: game.allPlayersReady
                  ? 'الكل جاهز — ابدأ إعلان الجريمة'
                  : 'في انتظار الجميع ($readyCount من ${game.players.length})',
              icon: LucideIcons.arrowLeft,
              onPressed: game.allPlayersReady
                  ? () => controller.proceedToIntro()
                  : null,
            ),
          ),
        ),
      ],
    );
  }
}

/// Reusable Secret Character Dossier Card (84px Illustrated Avatar + Solid Matte Banner).
class SecretDossierCard extends StatelessWidget {
  final PlayerState player;
  final bool hideRoleOnly;
  final VoidCallback onToggleHideRole;

  const SecretDossierCard({
    super.key,
    required this.player,
    required this.hideRoleOnly,
    required this.onToggleHideRole,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.mafioso;
    final role = player.role;
    return SoftCard(
      radius: 28,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const NoirStamp(
                text: 'سري للغاية',
                color: MafiosoColors.crimsonEnd,
              ),
              TactileScale(
                onTap: onToggleHideRole,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: p.cardElevated,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        hideRoleOnly ? LucideIcons.eye : LucideIcons.eyeOff,
                        size: 15,
                        color: p.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        hideRoleOnly ? 'إظهار الدور' : 'إخفاء الدور فقط',
                        style: TextStyle(
                          color: p.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SuspectAvatar(
            name: role?.name ?? player.name,
            job: role?.job,
            avatarKey: role?.avatarKey,
            size: 84,
            isHighlighted: true,
          ),
          const SizedBox(height: 12),
          Text(
            role?.fullLabel ?? player.name,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: p.textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.cardElevated,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'موقفك في القضية',
                  style: TextStyle(
                    color: p.cobaltSoftFg,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  role?.stance ?? '',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 14.5,
                    height: 1.55,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SolidRoleBanner(
            isMafioso: player.isMafioso == true,
            partnerLabel: player.partnerLabel,
            hidden: hideRoleOnly,
          ),
        ],
      ),
    );
  }
}
