import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../models/game_models.dart';
import '../../providers/game_providers.dart';
import '../../theme/mafioso_theme.dart';
import '../../widgets/noir_sheets.dart';
import '../../widgets/noir_widgets.dart';
import 'lobby_screen.dart';
import 'phases/endgame_views.dart';
import 'phases/intro_and_investigation_view.dart';
import 'phases/role_reveal_view.dart';
import 'phases/voting_and_elimination_view.dart';

/// Unified Game Flow Shell using Thamra AmbientScaffold, PopScope, and AnimatedSwitcher.
class GameFlowScreen extends ConsumerWidget {
  const GameFlowScreen({super.key});

  String _titleForPhase(GameState game) {
    switch (game.phase) {
      case GamePhase.lobby:
        return game.mode == GameMode.onlineRoom
            ? 'الغرفة الأونلاين'
            : 'إعداد اللاعبين';
      case GamePhase.roleReveal:
        return 'ملفك السري — دورك';
      case GamePhase.intro:
        return 'إعلان الجريمة';
      case GamePhase.investigation:
        final total = game.totalCluesForGame;
        return game.currentRound <= total
            ? 'الجولة ${game.currentRound} من $total'
            : 'الجولة ${game.currentRound}';
      case GamePhase.voting:
        return game.isTieBreaker ? 'جولة إعادة التصويت' : 'التصويت';
      case GamePhase.eliminationReveal:
        return 'السجن وكشف الهوية';
      case GamePhase.finalShowdown:
        return 'المواجهة النهائية';
      case GamePhase.juryVoting:
        return 'حكم هيئة المحلفين';
      case GamePhase.gameOver:
        return 'نتيجة القضية';
    }
  }

  Future<bool> _confirmExit(BuildContext context, WidgetRef ref) async {
    final game = ref.read(gameControllerProvider);
    if (game.phase == GamePhase.lobby || game.phase == GamePhase.gameOver) {
      await ref.read(gameControllerProvider.notifier).exitToHome();
      return true;
    }

    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(LucideIcons.triangleAlert, color: MafiosoColors.crimson),
            SizedBox(width: 8),
            Text('الخروج من القضية؟'),
          ],
        ),
        content: const Text(
          'الجولة شغالة دلوقتي. لو خرجت هتفقد تقدم القضية الحالية، متأكد إنك عايز تخرج؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('استمرار في اللعب'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: MafiosoColors.crimson,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            child: const Text('خروج'),
          ),
        ],
      ),
    );

    if (shouldLeave == true) {
      await ref.read(gameControllerProvider.notifier).exitToHome();
      return true;
    }
    return false;
  }

  Widget _buildPhaseBody(GamePhase phase) {
    switch (phase) {
      case GamePhase.lobby:
        return const LobbyView(key: ValueKey('lobby'));
      case GamePhase.roleReveal:
        return const RoleRevealView(key: ValueKey('role_reveal'));
      case GamePhase.intro:
        return const IntroView(key: ValueKey('intro'));
      case GamePhase.investigation:
        return const InvestigationView(key: ValueKey('investigation'));
      case GamePhase.voting:
        return const VotingView(key: ValueKey('voting'));
      case GamePhase.eliminationReveal:
        return const EliminationRevealView(key: ValueKey('elimination_reveal'));
      case GamePhase.finalShowdown:
        return const FinalShowdownView(key: ValueKey('final_showdown'));
      case GamePhase.juryVoting:
        return const JuryVotingView(key: ValueKey('jury_voting'));
      case GamePhase.gameOver:
        return const GameOverView(key: ValueKey('game_over'));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final game = ref.watch(gameControllerProvider);
    final showSummaryAction = game.activeCase != null &&
        (game.phase == GamePhase.investigation ||
            game.phase == GamePhase.voting ||
            game.phase == GamePhase.finalShowdown);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final confirmed = await _confirmExit(context, ref);
        if (confirmed && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: AmbientScaffold(
        appBar: AppBar(
          title: Text(_titleForPhase(game)),
          leading: Padding(
            padding: const EdgeInsets.all(6),
            child: CircularGlassIconButton(
              icon: LucideIcons.x,
              tooltip: 'خروج',
              onTap: () async {
                final confirmed = await _confirmExit(context, ref);
                if (confirmed && context.mounted) {
                  Navigator.of(context).pop();
                }
              },
            ),
          ),
          actions: [
            if (showSummaryAction)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: CircularGlassIconButton(
                  icon: LucideIcons.fileText,
                  iconColor: context.mafioso.cobaltSoftFg,
                  tooltip: 'ملخص الجريمة',
                  onTap: () => showCrimeSummarySheet(
                    context,
                    activeCase: game.activeCase!,
                  ),
                ),
              ),
          ],
        ),
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: _buildPhaseBody(game.phase),
        ),
      ),
    );
  }
}
