import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../models/game_models.dart';
import '../providers/game_providers.dart';
import '../theme/mafioso_theme.dart';
import '../widgets/noir_widgets.dart';

class LobbyView extends ConsumerStatefulWidget {
  const LobbyView({super.key});

  @override
  ConsumerState<LobbyView> createState() => _LobbyViewState();
}

class _LobbyViewState extends ConsumerState<LobbyView> {
  final List<TextEditingController> _nameControllers = [];
  bool _initialized = false;

  @override
  void dispose() {
    for (final c in _nameControllers) {
      c.dispose();
    }
    super.dispose();
  }

  /// Ensures controllers exist with EMPTY text (hintText-only placeholder!)
  /// so users can type immediately without erasing "اللاعب 1".
  void _ensureControllersCount(int targetCount) {
    final count = targetCount.clamp(4, 8);
    if (!_initialized) {
      for (var i = 0; i < count; i++) {
        _nameControllers.add(TextEditingController());
      }
      _initialized = true;
      return;
    }
    while (_nameControllers.length < count) {
      _nameControllers.add(TextEditingController());
    }
    while (_nameControllers.length > count) {
      _nameControllers.removeLast().dispose();
    }
  }

  void _syncNamesToController() {
    final names = _nameControllers.map((c) => c.text).toList();
    ref.read(gameControllerProvider.notifier).setSinglePhonePlayers(names);
  }

  void _setPlayerCount(int newCount) {
    HapticFeedback.lightImpact();
    setState(() {
      _ensureControllersCount(newCount);
    });
    _syncNamesToController();
  }

  void _addPlayer() {
    if (_nameControllers.length >= 8) return;
    _setPlayerCount(_nameControllers.length + 1);
  }

  void _removePlayerAt(int index) {
    if (_nameControllers.length <= 4) return;
    HapticFeedback.lightImpact();
    setState(() {
      _nameControllers[index].dispose();
      _nameControllers.removeAt(index);
    });
    _syncNamesToController();
  }

  Future<void> _openAiGeneratorSheet() async {
    final themeController = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        bool generating = false;
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                4,
                20,
                MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionHeader(
                      title: 'توليد قضية بالذكاء الاصطناعي',
                      subtitle: 'اكتب فكرة أو مكان (اختياري) وهنجهز لك قضية جديدة',
                      accentColor: MafiosoColors.cobaltBright,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: themeController,
                      decoration: const InputDecoration(
                        hintText: 'مثال: في فرح شعبي، على مركب نيلي، في فندق قديم...',
                        prefixIcon: Icon(LucideIcons.sparkles, size: 19),
                      ),
                    ),
                    const SizedBox(height: 18),
                    TactileButton(
                      label: 'توليد القضية الآن',
                      icon: LucideIcons.wandSparkles,
                      gradientColors: const [
                        MafiosoColors.cobaltStart,
                        MafiosoColors.cobaltEnd,
                      ],
                      isLoading: generating,
                      onPressed: () async {
                        setModalState(() => generating = true);
                        await ref
                            .read(gameControllerProvider.notifier)
                            .generateAiCase(themeIdea: themeController.text);
                        if (ctx.mounted) Navigator.of(ctx).pop();
                      },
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

  Future<void> _showRoomQrDialog(String code) async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'كود الانضمام للغرفة',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                code,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: MafiosoColors.cobaltBright,
                  letterSpacing: 4,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: QrImageView(
                  data: code,
                  size: 210,
                  backgroundColor: Colors.white,
                ),
              ),
              const SizedBox(height: 16),
              TactileButton(
                label: 'إغلاق',
                tonal: true,
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.mafioso;
    final game = ref.watch(gameControllerProvider);
    final controller = ref.read(gameControllerProvider.notifier);
    final storage = ref.read(storageServiceProvider);
    final isOnline = game.mode == GameMode.onlineRoom;
    final playerCount = isOnline
        ? game.players.length
        : (_initialized ? _nameControllers.length : game.players.length);
    final canChooseTwoMafiosos = playerCount >= 6;

    if (!isOnline && !_initialized) {
      _ensureControllersCount(game.players.length);
    }

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 110),
          children: [
            // Online Room Code Card
            if (isOnline && game.roomCode != null) ...[
              SoftCard(
                radius: 26,
                child: Column(
                  children: [
                    Text(
                      'كود الغرفة',
                      style: TextStyle(
                        color: p.textSecondary,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      game.roomCode!,
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 5,
                        color: MafiosoColors.cobaltBright,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TactileButton(
                            label: 'نسخ الكود',
                            icon: LucideIcons.copy,
                            tonal: true,
                            height: 44,
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(text: game.roomCode!),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('تم نسخ كود الغرفة!'),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TactileButton(
                            label: 'مشاركة QR',
                            icon: LucideIcons.qrCode,
                            tonal: true,
                            height: 44,
                            onPressed: () => _showRoomQrDialog(game.roomCode!),
                          ),
                        ),
                        const SizedBox(width: 8),
                        CircularGlassIconButton(
                          icon: LucideIcons.share2,
                          iconColor: p.cobaltSoftFg,
                          onTap: () {
                            Share.share(
                              'انضم معايا في لعبة مافيوسو! كود الغرفة: ${game.roomCode}',
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
            ],

            // Dynamic Player Count & Names Card
            SectionHeader(
              title: 'اللاعبون ($playerCount من 8)',
              subtitle: isOnline
                  ? 'بانتظار انضمام 4 إلى 8 لاعبين'
                  : 'اختر العدد واكتب الأسماء (أو اتركها افتراضية)',
              accentColor: MafiosoColors.cobaltBright,
              trailing: (!isOnline && _nameControllers.length < 8)
                  ? TactileScale(
                      onTap: _addPlayer,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: p.cobaltSoftBg,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              LucideIcons.plus,
                              size: 15,
                              color: p.cobaltSoftFg,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'إضافة لاعب',
                              style: TextStyle(
                                color: p.cobaltSoftFg,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(height: 12),

            // Dynamic 4 • 5 • 6 • 7 • 8 Interactive Count Chips (Single Phone)
            if (!isOnline) ...[
              Row(
                children: [4, 5, 6, 7, 8].map((count) {
                  final selected = _nameControllers.length == count;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: TactileScale(
                        onTap: () => _setPlayerCount(count),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          decoration: BoxDecoration(
                            gradient: selected
                                ? const LinearGradient(
                                    colors: [
                                      MafiosoColors.cobaltStart,
                                      MafiosoColors.cobaltEnd,
                                    ],
                                  )
                                : null,
                            color: selected ? null : p.card,
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: p.cardShadow,
                          ),
                          child: Center(
                            child: Text(
                              '$count',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: selected ? Colors.white : p.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
            ],

            SoftCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  if (!isOnline)
                    ...List.generate(_nameControllers.length, (i) {
                      return Padding(
                        padding: EdgeInsets.only(
                          bottom: i == _nameControllers.length - 1 ? 0 : 10,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _nameControllers[i],
                                onChanged: (_) => _syncNamesToController(),
                                textInputAction: i == _nameControllers.length - 1
                                    ? TextInputAction.done
                                    : TextInputAction.next,
                                decoration: InputDecoration(
                                  // Placeholder ONLY — controller starts empty!
                                  hintText: 'اللاعب ${i + 1}',
                                  prefixIcon: Icon(
                                    LucideIcons.user,
                                    size: 18,
                                    color: p.cobaltSoftFg,
                                  ),
                                ),
                              ),
                            ),
                            if (_nameControllers.length > 4) ...[
                              const SizedBox(width: 8),
                              TactileScale(
                                onTap: () => _removePlayerAt(i),
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: p.crimsonSoftBg,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Icon(
                                    LucideIcons.x,
                                    size: 18,
                                    color: p.crimsonSoftFg,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    })
                  else
                    ...game.players.map((player) {
                      final isPlayerHost = player.userId == game.hostUserId;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: p.cardElevated,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              LucideIcons.userCheck,
                              color: p.emeraldSoftFg,
                              size: 18,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                player.name,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (isPlayerHost)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: MafiosoColors.crimson,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: const Text(
                                  'القائد',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Mafioso Count Card (1 Classic vs 2 Gang for 6-8 players)
            if (game.isHost) ...[
              const SectionHeader(
                title: 'عدد المافيوسو',
                accentColor: MafiosoColors.crimsonStart,
              ),
              const SizedBox(height: 10),
              SoftCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: p.cardElevated,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _MafiosoOptionPill(
                              label: '1 مافيوسو (كلاسيكي)',
                              selected:
                                  !canChooseTwoMafiosos || game.mafiosoCount == 1,
                              enabled: true,
                              onTap: () => controller.setMafiosoCount(1),
                            ),
                          ),
                          Expanded(
                            child: _MafiosoOptionPill(
                              label: '2 مافيوسو (عصابة)',
                              selected:
                                  canChooseTwoMafiosos && game.mafiosoCount == 2,
                              enabled: canChooseTwoMafiosos,
                              onTap: () => controller.setMafiosoCount(2),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      canChooseTwoMafiosos
                          ? 'في وضع العصابة، الاتنين مافيوسو بيعرفوا بعض عشان يغطوا على بعض.'
                          : 'وضع 2 مافيوسو (عصابة) يتفتح تلقائياً عند اختيار 6 إلى 8 لاعبين.',
                      style: TextStyle(
                        color: p.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Case Source Card
              const SectionHeader(
                title: 'ملف القضية',
                accentColor: MafiosoColors.emeraldBright,
              ),
              const SizedBox(height: 10),
              SoftCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: p.cardElevated,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            game.activeCase?.isAiGenerated == true
                                ? LucideIcons.sparkles
                                : LucideIcons.fileText,
                            color: game.activeCase?.isAiGenerated == true
                                ? MafiosoColors.amberText
                                : p.cobaltSoftFg,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              game.activeCase != null
                                  ? game.activeCase!.title
                                  : 'قضية عشوائية غير ملعوبة (${storage.unplayedCount} متاحة)',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: p.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TactileButton(
                            label: 'قضية من البنك',
                            icon: LucideIcons.shuffle,
                            tonal: true,
                            height: 46,
                            onPressed: () {
                              final picked = storage.pickRandomUnplayedCase(
                                excludeId: game.activeCase?.id,
                              );
                              if (picked != null) {
                                controller.setSelectedCase(picked);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TactileButton(
                            label: 'توليد بالذكاء الاصطناعي',
                            icon: LucideIcons.sparkles,
                            gradientColors: const [
                              MafiosoColors.cobaltStart,
                              MafiosoColors.cobaltEnd,
                            ],
                            height: 46,
                            isLoading: game.isBusy,
                            onPressed: _openAiGeneratorSheet,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],

            if (game.errorMessage != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.amberSoftBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  game.errorMessage!,
                  style: TextStyle(
                    color: p.amberSoftFg,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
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
            child: game.isHost
                ? TactileButton(
                    label: 'توزيع الأدوار السرية',
                    icon: LucideIcons.play,
                    isLoading: game.isBusy,
                    onPressed: playerCount >= 4
                        ? () {
                            if (!isOnline) _syncNamesToController();
                            controller.startGame();
                          }
                        : null,
                  )
                : Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: p.cobaltSoftFg,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'في انتظار قائد الغرفة لبدء القضية...',
                          style: TextStyle(
                            color: p.cobaltSoftFg,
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
}

class _MafiosoOptionPill extends StatelessWidget {
  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  const _MafiosoOptionPill({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.mafioso;
    return TactileScale(
      enabled: enabled,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  colors: [MafiosoColors.crimsonStart, MafiosoColors.crimsonEnd],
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
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: !enabled
                    ? p.textMuted.withValues(alpha: 0.5)
                    : (selected ? Colors.white : p.textSecondary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
