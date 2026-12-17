import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:provider/provider.dart';
import '../services/game_manager.dart';
import '../models/game_state.dart';
import '../utils/constants.dart';
import '../widgets/achievement_toast_overlay.dart';
import '../widgets/game_card.dart';
import '../widgets/how_to_play_dialog.dart';
import '../models/round_summary.dart';
import '../widgets/pachinko_board.dart';
import '../widgets/round_summary_panel.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  late final GameManager _gameManager;
  final GlobalKey _headerKey = GlobalKey();
  AchievementToastOverlayState? _toasts;
  late final AppLifecycleListener _lifecycleListener;

  @override
  void initState() {
    super.initState();
    _gameManager = context.read<GameManager>()..attachVsync(this);
    _toasts = AchievementToastOverlay.of(context);
    _lifecycleListener = AppLifecycleListener(onHide: _pauseWhileHidden);
    _gameManager.lastLanding.addListener(_announceLanding);
    // The header has no size until the first frame has been laid out
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _anchorToastsBelowHeader());
  }

  /// Tells the toast overlay how tall the score header is, so an achievement
  /// toast starts below it and the score, ball count and level stay readable.
  void _anchorToastsBelowHeader() {
    if (!mounted) return;
    final headerHeight = _headerKey.currentContext?.size?.height;
    if (headerHeight != null) _toasts?.anchorToasts(this, headerHeight);
  }

  /// Pauses a ball in play when the app is no longer visible (Home, the app
  /// switcher). Frames stop while the app is hidden, so without this the
  /// ball would play on the moment it returned, before the player is ready.
  /// The player resumes with the Resume button.
  void _pauseWhileHidden() {
    if (_gameManager.gameState.phase == GamePhase.playing) {
      _gameManager.pauseGame();
    }
  }

  /// Tells a screen reader where the last ball landed and what it won:
  /// "1,000 points, centre slot". The board is one canvas, so this is how a
  /// player who cannot see it learns how a ball went.
  void _announceLanding() {
    final landing = _gameManager.lastLanding.value;
    if (landing == null || !mounted) return;
    SemanticsService.sendAnnouncement(
      View.of(context),
      GameStrings.ballLanded(
          groupedThousands(landing.points), landing.slotName),
      TextDirection.ltr,
    );
  }

  @override
  void dispose() {
    _gameManager.lastLanding.removeListener(_announceLanding);
    _lifecycleListener.dispose();
    // Leaving the screen abandons the game in progress: letting go of this
    // screen's clock stops it playing on in the background. A newer game
    // screen that has already taken the loop over keeps it
    _gameManager.detachVsync(this);
    // The overlay is an ancestor, and an ancestor cannot be rebuilt while this
    // subtree is being torn down, so the release waits for the frame to end
    final toasts = _toasts;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (toasts != null && toasts.mounted) toasts.releaseToasts(this);
    });
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GameConstants.backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // Game HUD. Its height changes with the text scale, and the toast
            // anchor has to follow it
            NotificationListener<SizeChangedLayoutNotification>(
              onNotification: (_) {
                // Sent during layout, when the overlay cannot be rebuilt yet
                WidgetsBinding.instance
                    .addPostFrameCallback((_) => _anchorToastsBelowHeader());
                return true;
              },
              child: SizeChangedLayoutNotifier(
                key: _headerKey,
                child: _GameHUD(),
              ),
            ),

            // Game Board
            Expanded(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Rebuilt only when the level changes: the panel's colour is
                  // the level's band
                  Selector<GameManager, int>(
                    selector: (context, gameManager) =>
                        gameManager.gameState.currentLevelNumber,
                    builder: (context, levelNumber, child) => Container(
                      margin: const EdgeInsets.all(8.0),
                      decoration: BoxDecoration(
                        // The felt darkens to this at the board's foot, so the
                        // strip under the board continues it
                        color:
                            GameConstants.bandForLevel(levelNumber).feltShade,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: GameConstants.bandForLevel(levelNumber)
                              .rim
                              .withValues(alpha: 0.3),
                          width: 2,
                        ),
                      ),
                      child: child,
                    ),
                    child: const PachinkoBoard(),
                  ),
                  const _RoundSummaryOverlay(),
                ],
              ),
            ),

            // Game Controls
            _GameControls(),
          ],
        ),
      ),
    );
  }
}

/// The score, the balls left and the level: three matching tiles in one row.
class _GameHUD extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<GameManager>(
      builder: (context, gameManager, child) {
        final gameState = gameManager.gameState;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
          child: Row(
            children: [
              Expanded(
                child: _HUDItem(
                  icon: Icons.star,
                  label: GameStrings.score,
                  // The level's own points, as the round summary, the stars
                  // and the high scores count them, not the session's total
                  value: gameState.levelScore.toString(),
                  countTo: gameState.levelScore,
                  // Gold is the score's colour and nothing else's in the header
                  color: GameConstants.secondaryColor,
                  valueColor: GameConstants.secondaryColor,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _HUDItem(
                  icon: Icons.sports_golf,
                  label: GameStrings.ballsRemaining,
                  semanticLabel: GameStrings.ballsLeft,
                  value: gameState.ballsRemaining.toString(),
                  color: GameConstants.ballColor,
                  highlighted: gameState.ballCountHighlighted,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _HUDItem(
                  icon: Icons.layers,
                  label: GameStrings.level,
                  value: gameState.daily == null
                      ? gameState.currentLevelNumber.toString()
                      : GameStrings.daily,
                  color: GameConstants.primaryColor,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// One stat tile: icon and label on a line, the value under them.
class _HUDItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final Color valueColor;
  final bool highlighted;

  /// When set, the value counts up to this number instead of jumping to it.
  final int? countTo;

  /// What a screen reader calls the value, when it is not [label].
  final String? semanticLabel;

  const _HUDItem({
    required this.icon,
    required this.label,
    this.semanticLabel,
    required this.value,
    required this.color,
    this.valueColor = GameConstants.inkColor,
    this.highlighted = false,
    this.countTo,
  });

  @override
  Widget build(BuildContext context) {
    // A screen reader hears the label and the value as one, and the value as
    // it is, not partway through counting up
    final countTo = this.countTo;
    return Semantics(
      container: true,
      label: semanticLabel ?? label,
      value: countTo == null ? value : groupedThousands(countTo),
      excludeSemantics: true,
      child: _tile(context, countTo),
    );
  }

  Widget _tile(BuildContext context, int? countTo) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: highlighted
            ? GameConstants.bonusBallColor.withValues(alpha: 0.25)
            : GameConstants.surfaceColor,
        borderRadius: BorderRadius.circular(10),
        // The same width in both states: a change would resize the header
        border: Border.all(
          color: highlighted
              ? GameConstants.bonusBallColor
              : GameConstants.mutedColor.withValues(alpha: 0.25),
          width: 1.5,
        ),
      ),
      // The label over the value, so neither has to share the tile's width
      // with the other: a narrow tile or a large font shrinks them, never cuts
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  color: highlighted ? GameConstants.bonusBallColor : color,
                  size: 14,
                ),
                const SizedBox(width: 4),
                Text(
                  label,
                  maxLines: 1,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: highlighted
                            ? GameConstants.bonusBallColor
                            : GameConstants.mutedColor,
                      ),
                ),
              ],
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: countTo == null
                ? _valueText(context, value)
                : TweenAnimationBuilder<double>(
                    // No begin: the first build shows the number as it is,
                    // and each later change runs from the number on screen
                    tween: Tween<double>(end: countTo.toDouble()),
                    duration: const Duration(milliseconds: 400),
                    builder: (context, shown, child) =>
                        _valueText(context, shown.round().toString()),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _valueText(BuildContext context, String shown) => Text(
        shown,
        maxLines: 1,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: highlighted ? GameConstants.bonusBallColor : valueColor,
              fontWeight: FontWeight.bold,
            ),
      );
}

/// The round summary, over the board once the last ball has landed. It
/// replaces the bare Next Level button the controls row used to grow.
class _RoundSummaryOverlay extends StatelessWidget {
  const _RoundSummaryOverlay();

  @override
  Widget build(BuildContext context) {
    return Consumer<GameManager>(
      builder: (context, gameManager, child) {
        final gameState = gameManager.gameState;
        if (gameState.phase != GamePhase.gameOver ||
            gameState.ballsRemaining > 0) {
          return const SizedBox.shrink();
        }

        return Padding(
          padding: const EdgeInsets.all(24.0),
          child: RoundSummaryPanel(
            summary: RoundSummary.of(gameState,
                isNewBest: gameManager.roundIsNewBest),
            // Leaving does what Back does: the screen's dispose stops the loop
            onMenu: () => Navigator.of(context).pop(),
            onReplay: gameManager.resetGame,
            onNextLevel: gameManager.nextLevel,
            nextLevelOpen: gameManager.nextLevelOpen,
          ),
        );
      },
    );
  }
}

class _GameControls extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<GameManager>(
      builder: (context, gameManager, child) {
        final gameState = gameManager.gameState;

        return Container(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Back button
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                tooltip: GameStrings.back,
                icon: const Icon(Icons.arrow_back),
                style: IconButton.styleFrom(
                  backgroundColor: GameConstants.surfaceColor,
                  foregroundColor: GameConstants.inkColor,
                ),
              ),

              // Pause/Resume button
              if (gameState.phase == GamePhase.playing)
                IconButton(
                  onPressed: gameManager.pauseGame,
                  tooltip: GameStrings.pause,
                  icon: const Icon(Icons.pause),
                  style: IconButton.styleFrom(
                    backgroundColor: GameConstants.primaryColor,
                    foregroundColor: GameConstants.onPrimaryColor,
                  ),
                )
              else if (gameState.phase == GamePhase.ready &&
                  gameState.activeBalls.isNotEmpty)
                IconButton(
                  onPressed: gameManager.resumeGame,
                  tooltip: GameStrings.resume,
                  icon: const Icon(Icons.play_arrow),
                  style: IconButton.styleFrom(
                    backgroundColor: GameConstants.primaryColor,
                    foregroundColor: GameConstants.onPrimaryColor,
                  ),
                ),

              // Reset button
              IconButton(
                onPressed: gameManager.resetGame,
                tooltip: GameStrings.restart,
                icon: const Icon(Icons.restart_alt),
                style: IconButton.styleFrom(
                  backgroundColor: GameConstants.surfaceColor,
                  foregroundColor: GameConstants.inkColor,
                ),
              ),

              // How to Play. A ball in play is paused first, and stays paused
              // once the dialog is closed, as after the pause button
              IconButton(
                tooltip: GameStrings.howToPlay,
                onPressed: () {
                  if (gameState.phase == GamePhase.playing) {
                    gameManager.pauseGame();
                  }
                  showHowToPlay(context);
                },
                icon: const Icon(Icons.help_outline),
                style: IconButton.styleFrom(
                  backgroundColor: GameConstants.surfaceColor,
                  foregroundColor: GameConstants.inkColor,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
