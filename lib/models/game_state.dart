import 'dart:async';
import 'dart:math' as math;
import 'package:vector_math/vector_math_64.dart';
import 'package:flutter/material.dart';
import 'ball.dart';
import 'board_feature.dart';
import 'daily_board.dart';
import 'level.dart';
import 'peg.dart';
import 'slot.dart';
import 'confetti_particle.dart';
import '../utils/constants.dart';
import '../widgets/floating_text.dart';

enum GamePhase {
  loading,
  ready,
  launching,
  playing,
  ballsFalling,
  roundComplete,
  levelComplete,
  gameOver,
}

class GameState extends ChangeNotifier {
  Level? _currentLevel;
  int _currentLevelNumber = 1;
  int _score = 0;
  int _levelStartScore = 0;
  int _ballsRemaining = 20;
  final int _totalBalls = 20;
  final List<Ball> _activeBalls = [];
  GamePhase _phase = GamePhase.loading;
  bool _specialBonusTriggered = false;

  /// Seconds of play left to collect the rest of the prize pegs, from the
  /// first collected; null while none is collected or all are.
  double? _prizeWindowLeft;
  int _bonusBallsToAdd = 0;
  double _feverSecondsLeft = 0.0;
  int _feverPoints = 0;

  /// Whether a ball can only be launched once no ball is in play.
  ///
  /// On by default. Off, the player may launch while balls are in play, but
  /// not while the game is paused and not while the launcher is still
  /// carrying the last ball (see [launcherBusy]). The settings screen
  /// changes it through `GameManager.setSingleBallLaunch`.
  bool singleBallLaunch = true;

  /// Whether the launcher is carrying a ball up its channel. It carries one
  /// at a time, so the next launch waits for it. `GameManager` sets this at
  /// a launch and clears it when the ball leaves the channel.
  bool launcherBusy = false;

  /// Pause puts the phase back to [GamePhase.ready] with the balls still on
  /// the board; this is what tells a paused game from one that is ready.
  bool _paused = false;

  /// Whether the game is paused. No ball can be launched while it is.
  bool get isPaused => _paused;

  // Bonus screen auto-dismiss timer
  Timer? _bonusDisplayTimer;
  double _bonusOverlayOpacity = 0.0;

  // Visual effects
  final List<FloatingText> _floatingTexts = [];
  final List<ConfettiParticle> _confettiParticles = [];
  bool _ballCountHighlighted = false;
  double _ballCountHighlightTimer = 0.0;
  static const double _ballCountHighlightDuration = 1.0; // 1 second

  // Getters
  Level? get currentLevel => _currentLevel;
  int get currentLevelNumber => _currentLevelNumber;
  int get score => _score;

  /// Points won on the current level only. [score] is the running total across levels.
  int get levelScore => _score - _levelStartScore;
  int get ballsRemaining => _ballsRemaining;
  int get totalBalls => _totalBalls;
  List<Ball> get activeBalls => List.unmodifiable(_activeBalls);
  GamePhase get phase => _phase;
  bool get specialBonusTriggered => _specialBonusTriggered;

  /// Whether the fever is on: the bonus has triggered, and for
  /// [GameConstants.feverSeconds] of play after it every slot pays
  /// [GameConstants.feverMultiplier] times its value.
  bool get feverActive => _feverSecondsLeft > 0.0;

  /// The share of the fever still to run, from 1.0 when it starts to 0.0.
  double get feverRemaining => _feverSecondsLeft / GameConstants.feverSeconds;

  /// The points the fever has added on this level, over what the slots pay
  /// without it.
  int get feverPoints => _feverPoints;
  double get bonusOverlayOpacity => _bonusOverlayOpacity;

  /// The one gate for launching a ball.
  bool get canLaunchBall {
    if (_paused || launcherBusy || _ballsRemaining <= 0) return false;
    if (singleBallLaunch) {
      return _phase == GamePhase.ready && _activeBalls.isEmpty;
    }
    return _phase == GamePhase.ready || _phase == GamePhase.playing;
  }

  bool get isGameOver => _ballsRemaining <= 0 && _activeBalls.isEmpty;
  List<FloatingText> get floatingTexts => List.unmodifiable(_floatingTexts);
  List<ConfettiParticle> get confettiParticles =>
      List.unmodifiable(_confettiParticles);
  bool get ballCountHighlighted => _ballCountHighlighted;

  DailyBoard? _daily;

  /// The daily board being played, or null on an ordinary level.
  DailyBoard? get daily => _daily;

  /// Loads level [levelNumber], or the [daily] board, which plays with the
  /// level its date picks (see [DailyBoard.levelNumber]).
  void loadLevel(int levelNumber, {DailyBoard? daily}) {
    _levelStartScore = _score;
    _daily = daily;
    _currentLevelNumber = daily?.levelNumber ?? levelNumber;
    _currentLevel = daily?.generate() ??
        Level.generate(
            levelNumber, GameConstants.boardWidth, GameConstants.boardHeight);
    // A ball still in play belongs to the level being left
    _activeBalls.clear();
    _phase = GamePhase.ready;
    _paused = false;
    launcherBusy = false;
    _specialBonusTriggered = false;
    _prizeWindowLeft = null;
    _bonusBallsToAdd = 0;
    _feverPoints = 0;
    _tulipBalls = 0;
    _clearEffects();
    notifyListeners();
  }

  /// Starts a new run on [level], or on the [daily] board, with a full set
  /// of balls and no score.
  void startNewGame({int level = 1, DailyBoard? daily}) {
    _score = 0;
    _ballsRemaining = _totalBalls;
    loadLevel(level, daily: daily);
  }

  void launchBall(Ball ball) {
    if (!canLaunchBall) return;

    _ballsRemaining--;
    _activeBalls.add(ball);
    _phase = GamePhase.playing;
    notifyListeners();
  }

  void addScore(int points) {
    _score += points;
    notifyListeners();
  }

  /// Scores a ball landing in [slot] and returns the points it won: the
  /// slot's value, multiplied while the fever is on.
  int scoreLanding(Slot slot) {
    final points = feverActive
        ? slot.pointValue * GameConstants.feverMultiplier
        : slot.pointValue;
    _feverPoints += points - slot.pointValue;
    addScore(points);
    return points;
  }

  /// Pays out the balls a [tulip] gives for the ball it has just caught:
  /// [GameConstants.tulipPayoutBalls] more to launch, a gold popup over the
  /// tulip, and the ball count lit as it is for the bonus.
  void payTulip(Tulip tulip) {
    _ballsRemaining += GameConstants.tulipPayoutBalls;
    _tulipBalls += GameConstants.tulipPayoutBalls;
    _ballCountHighlighted = true;
    _ballCountHighlightTimer = _ballCountHighlightDuration;
    addFloatingText(
      '+${GameConstants.tulipPayoutBalls} balls',
      Offset(
          tulip.position.x, tulip.position.y - GameConstants.tulipRadius - 16),
      GameConstants.bonusBallColor,
      fontSize: 16,
    );
  }

  int _tulipBalls = 0;

  /// The balls tulips have paid out on this level.
  int get tulipBalls => _tulipBalls;

  /// Runs the fever down by [deltaTime] seconds of play. The game loop calls
  /// it only while a ball is in play.
  void updateFever(double deltaTime) {
    if (feverActive) {
      _feverSecondsLeft = math.max(0.0, _feverSecondsLeft - deltaTime);
    }
  }

  void removeBall(Ball ball) {
    _activeBalls.remove(ball);

    // Check if all balls have finished falling
    if (_activeBalls.isEmpty) {
      if (_bonusBallsToAdd > 0) {
        // Add bonus balls
        _ballsRemaining += _bonusBallsToAdd;
        _bonusBallsToAdd = 0;
        _phase = GamePhase.ready;
      } else if (_ballsRemaining > 0) {
        _phase = GamePhase.ready;
      } else {
        _phase = GamePhase.gameOver;
        // A fever still running has no ball left to pay, and an open tulip
        // none to catch; they would otherwise stay up behind the summary
        _feverSecondsLeft = 0.0;
        _closeTulips();
      }
    }
    notifyListeners();
  }

  /// How much of the prize window is left, from 1 when it opens to 0 when
  /// it closes; null while it is not open.
  double? get prizeWindowFraction {
    final left = _prizeWindowLeft;
    if (left == null) return null;
    return (left / GameConstants.prizeWindowSecondsFor(_currentLevelNumber))
        .clamp(0.0, 1.0);
  }

  /// Runs the window the level's prize pegs must all be won in, by
  /// [deltaTime] seconds of play: the loop calls it only while a ball is in
  /// play, as it does [updateFever]. The window opens at the first prize peg
  /// collected and lasts [GameConstants.prizeWindowSecondsFor] the level;
  /// if it closes before the last is won, the collected ones light again and
  /// the set starts over. That window is what keeps the bonus rare.
  void updatePrizeWindow(double deltaTime) {
    final prizes = _currentLevel?.specialPegs ?? const <Peg>[];
    final collected = prizes.where((peg) => peg.isCollected).length;
    if (collected == 0 || collected == prizes.length) {
      _prizeWindowLeft = null;
      return;
    }
    final left = (_prizeWindowLeft ??=
            GameConstants.prizeWindowSecondsFor(_currentLevelNumber)) -
        deltaTime;
    _prizeWindowLeft = left;
    if (left > 0) return;
    _prizeWindowLeft = null;
    for (final peg in prizes) {
      peg.reset();
    }
    // A ball's count is of the set it is collecting, so that Combo King,
    // one ball collecting every prize peg, counts each peg once
    for (final ball in _activeBalls) {
      ball.prizePegsCollected = 0;
    }
  }

  void triggerSpecialBonus() {
    if (_specialBonusTriggered) return;

    _specialBonusTriggered = true;
    _bonusOverlayOpacity = 1.0; // Show bonus overlay
    _bonusBallsToAdd = GameConstants.bonusBallsFor(_currentLevelNumber);
    _feverSecondsLeft = GameConstants.feverSeconds;

    // Spawn bonus balls immediately
    final level = _currentLevel;
    if (level != null) {
      // Spread evenly across the top of the playfield so each ball plays through the pegs
      final count = _bonusBallsToAdd;
      const spawnWidth =
          GameConstants.bonusBallSpawnMaxX - GameConstants.bonusBallSpawnMinX;
      for (int i = 0; i < count; i++) {
        final bonusBall = Ball(
          position: Vector2(
            GameConstants.bonusBallSpawnMinX + spawnWidth * i / (count - 1),
            GameConstants.bonusBallSpawnY,
          ),
          color: GameConstants.bonusBallColor,
        );
        _activeBalls.add(bonusBall);
      }
      _bonusBallsToAdd = 0; // Reset since we added them immediately

      // Trigger ball counter highlight
      _ballCountHighlighted = true;
      _ballCountHighlightTimer = _ballCountHighlightDuration;
    }

    // Auto-dismiss bonus overlay after 2.5 seconds
    _bonusDisplayTimer?.cancel();
    _bonusDisplayTimer = Timer(const Duration(milliseconds: 2500), () {
      _specialBonusTriggered = false;
      _bonusOverlayOpacity = 0.0;
      notifyListeners();
    });

    notifyListeners();
  }

  /// Add floating text for visual feedback
  void addFloatingText(String text, Offset position, Color color,
      {double fontSize = 20.0}) {
    _floatingTexts.add(FloatingText(
      text: text,
      startPosition: position,
      color: color,
      fontSize: fontSize,
    ));
    notifyListeners();
  }

  /// Lights [slot] for the ball that has just landed in it.
  void lightSlot(Slot slot) {
    slot.glow = 1.0;
    notifyListeners();
  }

  /// Fades the lit slots. Called by the game loop.
  void updateSlotLights(double deltaTime) {
    for (final slot in _currentLevel?.slots ?? const <Slot>[]) {
      if (slot.glow > 0.0) {
        slot.glow = math.max(0.0, slot.glow - deltaTime / slot.lightSeconds);
      }
    }
  }

  /// Whether any slot is still lit.
  bool get slotsLit =>
      _currentLevel?.slots.any((slot) => slot.glow > 0.0) ?? false;

  /// Update floating text animations
  void updateFloatingTexts(double deltaTime) {
    _floatingTexts.removeWhere((text) => text.update(deltaTime));
  }

  /// Spawn confetti particles at position
  void spawnConfetti(Vector2 position, int count) {
    final random = math.Random();

    for (int i = 0; i < count; i++) {
      final angle = (i / count) * 2 * math.pi + random.nextDouble() * 0.5;
      final speed = 100.0 + random.nextDouble() * 150.0;

      final particle = ConfettiParticle(
        position: position.clone(),
        velocity: Vector2(
          math.cos(angle) * speed,
          math.sin(angle) * speed - 200.0, // Initial upward bias
        ),
        color: _randomConfettiColor(random),
        size: 6.0 + random.nextDouble() * 6.0,
      );

      _confettiParticles.add(particle);
    }

    notifyListeners();
  }

  Color _randomConfettiColor(math.Random random) {
    // The palette's bright colours; gold leads because the bonus is gold
    const colors = [
      GameConstants.goldColor,
      GameConstants.magentaColor,
      GameConstants.violetColor,
      GameConstants.blueColor,
      GameConstants.cyanColor,
    ];
    return colors[random.nextInt(colors.length)];
  }

  /// Update confetti particle physics
  void updateConfetti(double deltaTime) {
    _confettiParticles.removeWhere((particle) => particle.update(deltaTime));
  }

  /// Update ball counter highlight animation
  void updateBallCountHighlight(double deltaTime) {
    if (_ballCountHighlightTimer > 0) {
      _ballCountHighlightTimer -= deltaTime;
      if (_ballCountHighlightTimer <= 0) {
        _ballCountHighlighted = false;
        _ballCountHighlightTimer = 0;
      }
    }
  }

  void nextLevel() {
    if (_currentLevel != null) {
      _currentLevelNumber++;
      loadLevel(_currentLevelNumber);
      _ballsRemaining = _totalBalls; // Reset balls for new level
    }
  }

  void resetLevel() {
    _score = _levelStartScore;
    _currentLevel?.reset();
    _activeBalls.clear();
    _ballsRemaining = _totalBalls;
    _phase = GamePhase.ready;
    _paused = false;
    launcherBusy = false;
    _specialBonusTriggered = false;
    _prizeWindowLeft = null;
    _bonusBallsToAdd = 0;
    _feverPoints = 0;
    _tulipBalls = 0;
    _clearEffects();
    notifyListeners();
  }

  /// Removes all transient visual effects (popups, confetti, bonus overlay),
  /// ends the fever and closes the tulips.
  void _clearEffects() {
    _feverSecondsLeft = 0.0;
    _closeTulips();
    _floatingTexts.clear();
    _confettiParticles.clear();
    _ballCountHighlighted = false;
    _ballCountHighlightTimer = 0.0;
    _bonusDisplayTimer?.cancel();
    _bonusOverlayOpacity = 0.0;
  }

  void _closeTulips() {
    for (final tulip in _currentLevel?.tulips ?? const <Tulip>[]) {
      tulip.close();
    }
  }

  void pauseGame() {
    if (_phase == GamePhase.playing) {
      _phase = GamePhase.ready;
      _paused = true;
      notifyListeners();
    }
  }

  void resumeGame() {
    _paused = false;
    if (_activeBalls.isNotEmpty) {
      _phase = GamePhase.playing;
      notifyListeners();
    }
  }

  void updatePhase(GamePhase newPhase) {
    _phase = newPhase;
    notifyListeners();
  }

  @override
  void dispose() {
    _bonusDisplayTimer?.cancel();
    super.dispose();
  }
}
