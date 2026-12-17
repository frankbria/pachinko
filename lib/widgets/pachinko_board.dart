import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';
import 'package:vector_math/vector_math_64.dart' as vm;
import '../services/game_manager.dart';
import '../services/physics_engine.dart';
import '../models/game_state.dart';
import '../models/level.dart';
import '../models/peg.dart';
import '../utils/constants.dart';
import 'board_effects.dart';
import 'board_features.dart';
import 'floating_text.dart';
import 'board_static_layer.dart';
import 'first_round_hints.dart';

/// How many of a ball's past positions the board draws behind it when
/// motion is reduced: enough to show which way it is going.
const int reducedMotionTrailLength = 2;

/// The shimmer strength a prize peg is drawn at when motion is reduced:
/// halfway through its breath, held still.
const double _restingShimmer = 0.3;

class PachinkoBoard extends StatefulWidget {
  const PachinkoBoard({super.key});

  @override
  State<PachinkoBoard> createState() => _PachinkoBoardState();
}

class _PachinkoBoardState extends State<PachinkoBoard>
    with SingleTickerProviderStateMixin {
  vm.Vector2? _dragStart;
  vm.Vector2? _dragEnd;
  bool _isDragging = false;
  double _currentScale = 1.0; // Store current scale for touch handling

  late final GameManager _gameManager;

  // Peg animation (the prize peg shimmer and the hit pulse) runs on the
  // board's own ticker, so it does not depend on the game loop ticking
  late final Ticker _pegTicker;
  Duration _lastPegTick = Duration.zero;
  final ValueNotifier<int> _pegFrame = ValueNotifier<int>(0);

  // What makes the board repaint. It repaints without rebuilding
  late final Listenable _repaint;

  // The felt, rail, pins and slots, recorded once per level
  final BoardStaticLayer _staticLayer = BoardStaticLayer();

  // Whether the system asks apps for less motion; the player's own choice,
  // when made, overrides it
  bool _systemDisablesAnimations = false;

  @override
  void initState() {
    super.initState();
    _gameManager = context.read<GameManager>();
    _pegTicker = createTicker(_onPegTick);
    _repaint =
        Listenable.merge([_gameManager, _gameManager.gameState, _pegFrame]);
    _gameManager.addListener(_syncPegTicker);
  }

  @override
  void dispose() {
    _gameManager.removeListener(_syncPegTicker);
    _pegTicker.dispose();
    _pegFrame.dispose();
    _staticLayer.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _systemDisablesAnimations = MediaQuery.disableAnimationsOf(context);
    _syncPegTicker();
  }

  bool get _reducesMotion => _gameManager.settings
      .reducesMotion(systemDisablesAnimations: _systemDisablesAnimations);

  /// Whether a peg needs the ticker: one in its hit pulse, or a prize peg
  /// shimmering, which it does not when motion is reduced.
  bool get _pegsAnimating {
    final reducesMotion = _reducesMotion;
    return _gameManager.gameState.currentLevel?.pegs.any(
            (peg) => peg.isAnimating && (peg.hasBeenHit || !reducesMotion)) ??
        false;
  }

  /// Runs the peg ticker while a peg is animating and stops it otherwise, so
  /// a board with nothing to animate draws no frames.
  void _syncPegTicker() {
    if (_pegsAnimating) {
      if (!_pegTicker.isActive) {
        _lastPegTick = Duration.zero;
        _pegTicker.start();
      }
    } else if (_pegTicker.isActive) {
      _pegTicker.stop();
    }
  }

  void _onPegTick(Duration elapsed) {
    final deltaTime = (elapsed - _lastPegTick).inMicroseconds /
        Duration.microsecondsPerSecond;
    _lastPegTick = elapsed;
    final pegs = _gameManager.gameState.currentLevel?.pegs ?? const <Peg>[];
    for (final peg in pegs) {
      peg.updateAnimation(deltaTime);
    }
    _pegFrame.value++;
    _syncPegTicker();
  }

  @override
  Widget build(BuildContext context) {
    final gameManager = _gameManager;
    return GestureDetector(
      onPanStart: (details) => _onPanStart(details, gameManager),
      onPanUpdate: (details) => _onPanUpdate(details, gameManager),
      onPanEnd: (details) => _onPanEnd(details, gameManager),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Calculate scale for touch handling
          final scaleX = constraints.maxWidth / GameConstants.boardWidth;
          final scaleY = constraints.maxHeight / GameConstants.boardHeight;
          _currentScale = scaleX < scaleY ? scaleX : scaleY;

          return Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(
                painter: _PachinkoBoardPainter(
                  gameManager: gameManager,
                  staticLayer: _staticLayer,
                  repaint: _repaint,
                  dragStart: _dragStart,
                  dragEnd: _dragEnd,
                  isDragging: _isDragging,
                  systemDisablesAnimations: _systemDisablesAnimations,
                ),
                size: Size.infinite,
              ),
              FirstRoundHints(scale: _currentScale),
            ],
          );
        },
      ),
    );
  }

  void _onPanStart(DragStartDetails details, GameManager gameManager) {
    if (!gameManager.gameState.canLaunchBall) return;

    // Check if tap is in launch area (bottom right)
    final tapX = details.localPosition.dx;
    final tapY = details.localPosition.dy;

    // Scale coordinates to game coordinates; a left-handed board is drawn
    // reflected, so a touch is reflected back
    final gameX = boardXOnScreen(tapX / _getScale(gameManager),
        mirrored: gameManager.settings.leftHanded);
    final gameY = tapY / _getScale(gameManager);

    // Check if tap is near the launch area
    if (gameX > GameConstants.launchChannelStartX - 50 &&
        gameY > GameConstants.launchChannelStartY - 50) {
      gameManager.startLaunchCharging();
      setState(() {
        _isDragging = true;
        _dragStart = vm.Vector2(tapX, tapY);
      });
    }
  }

  void _onPanUpdate(DragUpdateDetails details, GameManager gameManager) {
    if (!_isDragging || !gameManager.gameState.canLaunchBall) return;

    setState(() {
      _dragEnd = vm.Vector2(details.localPosition.dx, details.localPosition.dy);
    });

    // Calculate power based on drag distance
    if (_dragStart != null && _dragEnd != null) {
      final dragDistance = (_dragEnd! - _dragStart!).length;
      final power = (dragDistance / 2.0).clamp(0.0, 100.0); // 0 to 100
      gameManager.updateLaunchPower(power);
    }
  }

  void _onPanEnd(DragEndDetails details, GameManager gameManager) {
    if (_isDragging && gameManager.gameState.canLaunchBall) {
      gameManager.launchBall();
    }

    setState(() {
      _isDragging = false;
      _dragStart = null;
      _dragEnd = null;
    });
  }

  double _getScale(GameManager gameManager) {
    return _currentScale;
  }
}

class _PachinkoBoardPainter extends CustomPainter {
  final GameManager gameManager;
  final BoardStaticLayer staticLayer;
  final vm.Vector2? dragStart;
  final vm.Vector2? dragEnd;
  final bool isDragging;

  /// Whether the system asks for less motion. The painter reads the player's
  /// settings as it paints, so a change there shows at the next repaint.
  final bool systemDisablesAnimations;

  _PachinkoBoardPainter({
    required this.gameManager,
    required this.staticLayer,
    required Listenable repaint,
    this.dragStart,
    this.dragEnd,
    this.isDragging = false,
    this.systemDisablesAnimations = false,
  }) : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {
    final gameState = gameManager.gameState;
    final level = gameState.currentLevel;

    if (level == null) return;
    final reducesMotion = gameManager.settings
        .reducesMotion(systemDisablesAnimations: systemDisablesAnimations);
    final mirrored = gameManager.settings.leftHanded;

    // Scale the board to fit the available space
    final scaleX = size.width / GameConstants.boardWidth;
    final scaleY = size.height / GameConstants.boardHeight;
    final scale = scaleX < scaleY ? scaleX : scaleY;

    canvas.save();
    canvas.scale(scale);
    // For a left-handed player the whole board is reflected; what must read
    // the right way round is drawn through paintUnreflected
    if (mirrored) mirrorBoard(canvas);

    // Felt, rail, pins and slots: recorded once per level and replayed
    canvas.drawPicture(staticLayer.pictureFor(level, mirrored: mirrored));

    paintSlotLights(canvas, level.slots, mirrored: mirrored);
    paintFever(canvas, level.slots, remaining: gameState.feverRemaining);

    // A phone's screen is taller than the board; the counts go in the strip below it
    final roomBelow = size.height / scale - GameConstants.boardHeight;
    paintSlotCounts(canvas, level.slots,
        inTray: roomBelow >= slotTrayHeight + 8, mirrored: mirrored);

    _drawAnimatedPegs(canvas, level,
        reducesMotion: reducesMotion, mirrored: mirrored);
    // Tulips, the windmill and the centre gate move while a level is played
    paintBoardFeatures(canvas, level.features, mirrored: mirrored);
    final prizes = level.pegs.where((peg) => peg.type == PegType.special);
    paintPrizeLamps(
      canvas,
      total: prizes.length,
      collected: prizes.where((peg) => peg.isCollected).length,
      windowLeft: gameState.prizeWindowFraction,
      mirrored: mirrored,
    );

    // The bonus announcement dims the board. It goes under the balls, the
    // confetti and the score popups, which would be muddied beneath it
    if (gameState.specialBonusTriggered) {
      paintBonusOverlay(
        canvas,
        opacity: gameState.bonusOverlayOpacity,
        bonusBalls: GameConstants.bonusBallsFor(gameState.currentLevelNumber),
        mirrored: mirrored,
      );
    }

    // Draw balls
    _drawBalls(canvas, gameState,
        reducesMotion: reducesMotion, mirrored: mirrored);

    _drawLaunchArea(canvas, level, mirrored: mirrored);

    // Draw launch power indicator
    if (isDragging &&
        dragStart != null &&
        dragEnd != null &&
        gameState.canLaunchBall) {
      _drawLaunchPowerIndicator(canvas, mirrored: mirrored);
    }

    if (!reducesMotion) {
      for (final particle in gameState.confettiParticles) {
        paintConfettiPiece(canvas, particle);
      }
    }

    // Draw floating texts
    for (final floatingText in gameState.floatingTexts) {
      _drawFloatingText(canvas, floatingText, mirrored: mirrored);
    }

    canvas.restore();
  }

  /// Prize pegs, and any pin in the middle of its hit pulse. A pin at rest is
  /// in the static layer and is not drawn again here.
  ///
  /// A prize peg still to win is a gold sphere in a soft halo with two rings,
  /// which breathe with its shimmer. Once collected it is dim, with one thin
  /// ring and no halo, so that it is plain which prizes remain. When motion
  /// is reduced the rings hold still.
  void _drawAnimatedPegs(Canvas canvas, Level level,
      {required bool reducesMotion, required bool mirrored}) {
    for (final peg in level.pegs) {
      if (peg.type != PegType.special && !peg.isAnimating) continue;
      final centre = Offset(peg.position.x, peg.position.y);

      Paint ring(double width, double strength) => Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..color = GameConstants.specialPegColor.withValues(alpha: strength);

      // A hit: a gold ring that spreads from the peg and fades
      final flashing = peg.pulseGlowRadius > 0.0;
      if (flashing) {
        canvas.drawCircle(
            centre, peg.pulseGlowRadius, ring(2, peg.pulseGlowOpacity));
      }

      if (peg.type != PegType.special) {
        // A pin glows gold only for the moment of the hit
        paintSphere(
          canvas,
          centre,
          peg.radius,
          peg.renderColor,
          glowColour: flashing ? GameConstants.specialPegColor : null,
          mirrored: mirrored,
        );
      } else if (peg.isCollected) {
        paintSphere(canvas, centre, peg.radius, peg.renderColor,
            mirrored: mirrored);
        canvas.drawCircle(centre, peg.radius + 2, ring(1, 0.55));
      } else {
        // A prize still to win is a light: it has a halo and casts no shadow
        paintSphere(
          canvas,
          centre,
          peg.radius,
          peg.renderColor,
          castsShadow: false,
          glowColour: GameConstants.specialPegColor,
          mirrored: mirrored,
        );
        // shimmerIntensity runs from 0.0 to 0.6
        final shimmer = reducesMotion ? _restingShimmer : peg.shimmerIntensity;
        final strength = 0.5 + 0.7 * shimmer;
        canvas.drawCircle(centre, peg.radius + 3, ring(1.5, strength));
        canvas.drawCircle(centre, peg.radius + 6.5, ring(1, strength * 0.45));
      }
    }
  }

  /// Each ball as a shaded sphere over a soft glow, with a fading trail
  /// behind it: the ball is what the player has to follow. When motion is
  /// reduced the trail is its last [reducedMotionTrailLength] points.
  void _drawBalls(Canvas canvas, GameState gameState,
      {required bool reducesMotion, required bool mirrored}) {
    for (final ball in gameState.activeBalls) {
      if (!ball.isActive) continue;

      // Oldest first: each step nearer the ball is larger and more opaque
      final fullTrail = ball.trail;
      final trail = reducesMotion && fullTrail.length > reducedMotionTrailLength
          ? fullTrail.sublist(fullTrail.length - reducedMotionTrailLength)
          : fullTrail;
      for (int i = 0; i < trail.length; i++) {
        final nearness = (i + 1) / (trail.length + 1);
        canvas.drawCircle(
          Offset(trail[i].x, trail[i].y),
          ball.radius * (0.3 + 0.6 * nearness),
          Paint()..color = ball.color.withValues(alpha: 0.35 * nearness),
        );
      }

      paintSphere(
        canvas,
        Offset(ball.position.x, ball.position.y),
        ball.radius,
        ball.color,
        glowColour: ball.color,
        mirrored: mirrored,
      );
    }
  }

  /// The launch area's box, the resting marker and the hint. All of it stays
  /// inside the board: the box used to overhang the right edge and was cut
  /// off by the screen.
  void _drawLaunchArea(Canvas canvas, Level level, {required bool mirrored}) {
    const right = GameConstants.boardWidth - 4;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(
          GameConstants.launchChannelStartX - 16,
          GameConstants.launchChannelStartY - 20,
          right,
          GameConstants.launchChannelStartY + 20,
        ),
        const Radius.circular(8),
      ),
      Paint()..color = GameConstants.primaryColor.withValues(alpha: 0.2),
    );

    paintPlunger(canvas);

    // Draw launch point
    canvas.drawCircle(
      Offset(level.launchX, level.launchY),
      GameConstants.ballRadius,
      Paint()..color = GameConstants.ballColor,
    );

    // The hint, aligned to the box's outer edge so that it cannot run off the
    // board
    final textPainter = TextPainter(
      text: TextSpan(
        text: launchHintFor(gameManager.ballLauncher.phase),
        style: const TextStyle(
          color: GameConstants.inkColor,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
      // Flush with the board's edge, on whichever side the launcher is
      textAlign: mirrored ? TextAlign.left : TextAlign.right,
    );
    // Two short lines under the launch box, clear of the slots below. That
    // is where a popup rises from the right-hand slots, so the hint steps
    // aside for as long as one is over it, and it is also where the ghost
    // hand pulls the plunger down on a first round: the hand is the hint then
    textPainter.layout(maxWidth: 120);
    final hintAt = Offset(
        right - textPainter.width, GameConstants.launchChannelStartY + 25);
    final hint = hintAt & textPainter.size;
    final underPopup =
        gameManager.gameState.floatingTexts.any((popup) => scorePopupBounds(
              text: popup.text,
              centreTop: popup.currentPosition,
              fontSize: popup.fontSize,
            ).overlaps(hint));
    if (!underPopup && !gameManager.showsLaunchHint) {
      paintUnreflected(canvas,
          aboutX: hint.center.dx,
          mirrored: mirrored,
          paint: () => textPainter.paint(canvas, hintAt));
    }
  }

  /// The launch channel as the power meter, and the mark on the dome where
  /// a ball launched now would enter the field, while the player drags.
  void _drawLaunchPowerIndicator(Canvas canvas, {required bool mirrored}) {
    final launcher = gameManager.ballLauncher;
    final ratio = launcher.launchPower / launcher.maxPower;
    paintLaunchPower(canvas, ratio, mirrored: mirrored);
    final level = gameManager.gameState.currentLevel;
    paintEntryMarker(
        canvas,
        PhysicsEngine.entryXFor(launcher.launchPower,
            pegs: level?.pegs ?? const []),
        ratio);
  }

  void _drawFloatingText(Canvas canvas, FloatingText floatingText,
      {required bool mirrored}) {
    paintScorePopup(
      canvas,
      text: floatingText.text,
      centreTop: floatingText.currentPosition,
      colour: floatingText.color,
      fontSize: floatingText.fontSize,
      opacity: floatingText.opacity,
      mirrored: mirrored,
    );
  }

  /// The game's own changes reach the painter through its repaint listenable.
  /// A new painter only needs a repaint when what it was built with differs.
  @override
  bool shouldRepaint(covariant _PachinkoBoardPainter oldDelegate) =>
      oldDelegate.gameManager != gameManager ||
      oldDelegate.dragStart != dragStart ||
      oldDelegate.dragEnd != dragEnd ||
      oldDelegate.isDragging != isDragging ||
      oldDelegate.systemDisablesAnimations != systemDisablesAnimations;
}
