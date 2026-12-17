import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:pachinko_game/models/game_state.dart';
import 'package:pachinko_game/models/ball.dart';
import 'package:pachinko_game/models/board_feature.dart';
import 'package:pachinko_game/utils/constants.dart';
import 'package:vector_math/vector_math_64.dart';

/// Comprehensive unit tests for GameState model
///
/// Tests state management with ChangeNotifier, score tracking, ball launching,
/// bonus mechanics (5 + level/2 formula), level progression, game over conditions,
/// and ChangeNotifier notification behavior.
///
/// Testing Strategy:
/// - ChangeNotifier validation: Use listener callbacks to verify notifyListeners() calls
/// - State mutations: Verify state changes and listener notifications
/// - Bonus formula: Validate 5 + (level ~/ 2) calculation at different levels
/// - Phase transitions: Test GamePhase state machine with activeBalls and ballsRemaining
/// - Game over: Verify condition (ballsRemaining <= 0 && activeBalls.isEmpty)
void main() {
  group('GameState Initialization -', () {
    test(
        'given GameState constructor, when created, then initializes with default values',
        () {
      /// Validates initial state setup before any game starts
      /// Default state: score=0, balls=20, phase=loading, no active balls, no level loaded

      // Given / When
      final gameState = GameState();

      // Then
      expect(gameState.score, equals(0));
      expect(gameState.ballsRemaining, equals(20));
      expect(gameState.totalBalls, equals(20));
      expect(gameState.phase, equals(GamePhase.loading));
      expect(gameState.activeBalls, isEmpty);
      expect(gameState.currentLevel, isNull);
      expect(gameState.currentLevelNumber, equals(1));
      expect(gameState.specialBonusTriggered, isFalse);
      expect(gameState.isGameOver, isFalse);
      expect(gameState.canLaunchBall, isFalse); // phase != ready
    });

    test(
        'given GameState, when startNewGame called, then initializes game with level 1',
        () {
      /// Validates startNewGame() resets score, balls, and loads first level
      /// Sets phase to ready for ball launching

      // Given
      final gameState = GameState();

      // When
      gameState.startNewGame();

      // Then
      expect(gameState.score, equals(0));
      expect(gameState.ballsRemaining, equals(20));
      expect(gameState.phase, equals(GamePhase.ready));
      expect(gameState.currentLevel, isNotNull);
      expect(gameState.currentLevelNumber, equals(1));
      expect(gameState.canLaunchBall, isTrue);
    });

    test(
        'given GameState, when startNewGame called with custom level, then loads specified level',
        () {
      /// Validates startNewGame() can start at any level number

      // Given
      final gameState = GameState();

      // When
      gameState.startNewGame(level: 5);

      // Then
      expect(gameState.currentLevelNumber, equals(5));
      expect(gameState.currentLevel, isNotNull);
      expect(gameState.phase, equals(GamePhase.ready));
    });
  });

  group('Score Management -', () {
    test('given GameState, when addScore called, then score increases', () {
      /// Validates addScore() correctly adds points to cumulative score

      // Given
      final gameState = GameState();
      gameState.startNewGame();

      // When
      gameState.addScore(100);

      // Then
      expect(gameState.score, equals(100));
    });

    test(
        'given GameState, when addScore called multiple times, then score accumulates',
        () {
      /// Validates cumulative scoring across multiple addScore() calls

      // Given
      final gameState = GameState();
      gameState.startNewGame();

      // When
      gameState.addScore(100);
      gameState.addScore(250);
      gameState.addScore(50);

      // Then
      expect(gameState.score, equals(400));
    });

    test(
        'given GameState with listener, when addScore called, then notifyListeners triggered',
        () {
      /// Validates ChangeNotifier behavior: addScore() calls notifyListeners()
      /// Uses listener callback counter to verify notification

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      int listenerCallCount = 0;
      gameState.addListener(() {
        listenerCallCount++;
      });

      // When
      gameState.addScore(100);

      // Then - listener should be called
      expect(listenerCallCount, greaterThan(0));
      expect(gameState.score, equals(100));
    });
  });

  group('Ball Launching -', () {
    test(
        'given GameState ready, when launchBall called, then ballsRemaining decrements',
        () {
      /// Validates launchBall() decrements ballsRemaining counter

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      final initialBalls = gameState.ballsRemaining;
      final ball = Ball(position: Vector2(200, 300));

      // When
      gameState.launchBall(ball);

      // Then
      expect(gameState.ballsRemaining, equals(initialBalls - 1));
      expect(gameState.ballsRemaining, equals(19));
    });

    test(
        'given GameState ready, when launchBall called, then ball added to activeBalls',
        () {
      /// Validates launchBall() adds ball to active balls list

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      final ball = Ball(position: Vector2(200, 300));

      // When
      gameState.launchBall(ball);

      // Then
      expect(gameState.activeBalls.length, equals(1));
      expect(gameState.activeBalls.contains(ball), isTrue);
    });

    test(
        'given GameState ready, when launchBall called, then phase changes to playing',
        () {
      /// Validates launchBall() triggers phase transition: ready → playing

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      expect(gameState.phase, equals(GamePhase.ready));

      // When
      gameState.launchBall(Ball(position: Vector2(200, 300)));

      // Then
      expect(gameState.phase, equals(GamePhase.playing));
    });

    test(
        'given GameState with canLaunchBall false, when launchBall called, then no effect',
        () {
      /// Validates launchBall() guard condition: only works when canLaunchBall is true
      /// canLaunchBall requires phase==ready AND ballsRemaining>0

      // Given
      final gameState = GameState();
      // Don't call startNewGame - phase will be loading
      expect(gameState.canLaunchBall, isFalse);
      final initialBalls = gameState.ballsRemaining;

      // When
      gameState.launchBall(Ball(position: Vector2(200, 300)));

      // Then - no change
      expect(gameState.ballsRemaining, equals(initialBalls));
      expect(gameState.activeBalls, isEmpty);
    });

    test(
        'given GameState ready with listener, when launchBall called, then notifyListeners triggered',
        () {
      /// Validates ChangeNotifier behavior: launchBall() calls notifyListeners()

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      int listenerCallCount = 0;
      gameState.addListener(() {
        listenerCallCount++;
      });

      // When
      gameState.launchBall(Ball(position: Vector2(200, 300)));

      // Then
      expect(listenerCallCount, greaterThan(0));
    });

    test(
        'given GameState with multiple balls launched, when tracking, then ballsRemaining decrements correctly',
        () {
      /// Validates ball tracking across multiple launches

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      gameState.singleBallLaunch = false; // these launches overlap

      // When
      gameState.launchBall(Ball(position: Vector2(200, 300)));
      gameState.updatePhase(GamePhase.ready); // Reset to ready for next launch
      gameState.launchBall(Ball(position: Vector2(210, 300)));
      gameState.updatePhase(GamePhase.ready);
      gameState.launchBall(Ball(position: Vector2(220, 300)));

      // Then
      expect(gameState.ballsRemaining, equals(17)); // 20 - 3
      expect(gameState.activeBalls.length, equals(3));
    });
  });

  group('Ball Removal and Phase Transitions -', () {
    test(
        'given GameState with active ball, when removeBall called, then ball removed from activeBalls',
        () {
      /// Validates removeBall() removes ball from active list

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      final ball = Ball(position: Vector2(200, 300));
      gameState.launchBall(ball);
      expect(gameState.activeBalls.length, equals(1));

      // When
      gameState.removeBall(ball);

      // Then
      expect(gameState.activeBalls.length, equals(0));
    });

    test(
        'given GameState with last active ball, when removeBall called and balls remain, then phase returns to ready',
        () {
      /// Validates phase transition: when all balls removed but more balls available, return to ready

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      final ball = Ball(position: Vector2(200, 300));
      gameState.launchBall(ball);
      expect(gameState.ballsRemaining, greaterThan(0));

      // When
      gameState.removeBall(ball);

      // Then
      expect(gameState.activeBalls, isEmpty);
      expect(gameState.phase, equals(GamePhase.ready));
    });

    test(
        'given GameState with last ball, when removeBall called and no balls remain, then phase changes to gameOver',
        () {
      /// Validates game over condition: ballsRemaining==0 && activeBalls.isEmpty

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      gameState.singleBallLaunch = false; // these launches overlap
      // Launch all 20 balls
      for (int i = 0; i < 20; i++) {
        gameState.launchBall(Ball(position: Vector2(200.0 + i, 300)));
        if (i < 19) {
          gameState.updatePhase(GamePhase.ready); // Reset phase for next launch
        }
      }
      expect(gameState.ballsRemaining, equals(0));
      expect(gameState.activeBalls.length, equals(20));

      // When - remove all balls
      final ballsToRemove = List.from(gameState.activeBalls);
      for (final ball in ballsToRemove) {
        gameState.removeBall(ball);
      }

      // Then
      expect(gameState.phase, equals(GamePhase.gameOver));
      expect(gameState.isGameOver, isTrue);
    });

    test(
        'given GameState with listener, when removeBall called, then notifyListeners triggered',
        () {
      /// Validates ChangeNotifier behavior: removeBall() calls notifyListeners()

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      final ball = Ball(position: Vector2(200, 300));
      gameState.launchBall(ball);
      int listenerCallCount = 0;
      gameState.addListener(() {
        listenerCallCount++;
      });

      // When
      gameState.removeBall(ball);

      // Then
      expect(listenerCallCount, greaterThan(0));
    });
  });

  group('Bonus Mechanics -', () {
    group('the prize pegs\' window -', () {
      /// The prize pegs must all be collected within a window of seconds of
      /// play, from the first collected; when it closes, the collected ones
      /// light again. That is what keeps the bonus rare with the prize pegs
      /// inside the pins.
      final window = GameConstants.prizeWindowSecondsFor(1);

      GameState collectedTwo() {
        final state = GameState()..startNewGame(level: 1);
        final prizes = state.currentLevel!.specialPegs;
        prizes[0].onHit();
        prizes[1].onHit();
        return state;
      }

      test(
          'given two collected, when the window\'s seconds of play pass, then the collected ones light again',
          () {
        final state = collectedTwo();
        final prizes = state.currentLevel!.specialPegs;
        state.updatePrizeWindow(window - 0.1);
        expect(prizes.where((peg) => peg.isCollected), hasLength(2));
        state.updatePrizeWindow(0.2);
        expect(prizes.where((peg) => peg.isCollected), isEmpty);
        expect(prizes.every((peg) => peg.isHighlighted), isTrue);
      });

      test(
          'given the window running, then the share of it left is shown, and nothing once it closes',
          () {
        final state = collectedTwo();
        expect(state.prizeWindowFraction, isNull, reason: 'not yet opened');
        state.updatePrizeWindow(window / 4);
        expect(state.prizeWindowFraction, closeTo(0.75, 1e-9));
        state.updatePrizeWindow(window);
        expect(state.prizeWindowFraction, isNull);
      });

      test(
          'given a ball that collected two, when the set lights again, then its count starts over',
          () {
        // Otherwise one ball hitting the same pegs in two windows would
        // count five and win Combo King
        final state = collectedTwo();
        final ball = Ball(position: Vector2(200, 300))..prizePegsCollected = 2;
        state.launchBall(ball);
        state.updatePrizeWindow(window + 0.1);
        expect(ball.prizePegsCollected, 0);
      });

      test('given none collected, then play uses no window', () {
        final state = GameState()..startNewGame(level: 1);
        final prizes = state.currentLevel!.specialPegs;
        state.updatePrizeWindow(window * 2);
        // A fresh window: the first collected one stays for its full window
        prizes[0].onHit();
        state.updatePrizeWindow(window - 0.1);
        expect(prizes[0].isCollected, isTrue);
      });

      test('given all collected, then they stay collected', () {
        final state = GameState()..startNewGame(level: 1);
        final prizes = state.currentLevel!.specialPegs;
        for (final peg in prizes) {
          peg.onHit();
        }
        state.updatePrizeWindow(window * 2);
        expect(prizes.every((peg) => peg.isCollected), isTrue);
      });

      test(
          'given a window partly used, when the level restarts, it is full again',
          () {
        final state = collectedTwo();
        state.updatePrizeWindow(window - 0.1);
        state.resetLevel();
        final prizes = state.currentLevel!.specialPegs;
        prizes[0].onHit();
        state.updatePrizeWindow(window - 0.1);
        expect(prizes[0].isCollected, isTrue);
      });

      test('given later levels, then the window is shorter, down to level 20',
          () {
        for (int n = 2; n <= GameConstants.hardestLayoutLevel; n++) {
          expect(GameConstants.prizeWindowSecondsFor(n),
              lessThan(GameConstants.prizeWindowSecondsFor(n - 1)),
              reason: 'level $n');
        }
        expect(GameConstants.prizeWindowSecondsFor(60),
            GameConstants.prizeWindowSecondsHardest);
      });
    });

    test(
        'given GameState level 1, when triggerSpecialBonus called, then adds 5 bonus balls',
        () {
      /// Validates bonus formula: 5 + (level ~/ 2)
      /// Level 1: 5 + (1 ~/ 2) = 5 + 0 = 5 bonus balls

      // Given
      final gameState = GameState();
      gameState.startNewGame(level: 1);
      final initialActiveBalls = gameState.activeBalls.length;

      // When
      gameState.triggerSpecialBonus();

      // Then - 5 bonus balls added directly to activeBalls
      expect(gameState.activeBalls.length, equals(initialActiveBalls + 5));
    });

    test(
        'given GameState level 2, when triggerSpecialBonus called, then adds 6 bonus balls',
        () {
      /// Level 2: 5 + (2 ~/ 2) = 5 + 1 = 6 bonus balls

      // Given
      final gameState = GameState();
      gameState.startNewGame(level: 2);

      // When
      gameState.triggerSpecialBonus();

      // Then
      expect(gameState.activeBalls.length, equals(6));
    });

    test(
        'given GameState level 4, when triggerSpecialBonus called, then adds 7 bonus balls',
        () {
      /// Level 4: 5 + (4 ~/ 2) = 5 + 2 = 7 bonus balls

      // Given
      final gameState = GameState();
      gameState.startNewGame(level: 4);

      // When
      gameState.triggerSpecialBonus();

      // Then
      expect(gameState.activeBalls.length, equals(7));
    });

    test(
        'given GameState level 10, when triggerSpecialBonus called, then adds 10 bonus balls',
        () {
      /// Level 10: 5 + (10 ~/ 2) = 5 + 5 = 10 bonus balls

      // Given
      final gameState = GameState();
      gameState.startNewGame(level: 10);

      // When
      gameState.triggerSpecialBonus();

      // Then
      expect(gameState.activeBalls.length, equals(10));
    });

    test(
        'given levels 20, 21 and 60, when the bonus triggers, then it drops 15 balls: the bonus stops growing at level 20',
        () {
      for (final level in [20, 21, 60]) {
        final gameState = GameState()..startNewGame(level: level);
        addTearDown(gameState.dispose);

        gameState.triggerSpecialBonus();

        expect(gameState.activeBalls.length, 15, reason: 'level $level');
      }
    });

    test(
        'given GameState, when triggerSpecialBonus called, then specialBonusTriggered becomes true',
        () {
      /// Validates bonus trigger flag prevents multiple bonus activations

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      expect(gameState.specialBonusTriggered, isFalse);

      // When
      gameState.triggerSpecialBonus();

      // Then
      expect(gameState.specialBonusTriggered, isTrue);
    });

    test(
        'given bonus already triggered, when triggerSpecialBonus called again, then no additional balls added',
        () {
      /// Validates guard condition: bonus can only trigger once per level

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      gameState.triggerSpecialBonus();
      final ballsAfterFirstBonus = gameState.activeBalls.length;

      // When
      gameState.triggerSpecialBonus(); // Try to trigger again

      // Then - no additional balls added
      expect(gameState.activeBalls.length, equals(ballsAfterFirstBonus));
    });

    test(
        'given GameState with listener, when triggerSpecialBonus called, then notifyListeners triggered',
        () {
      /// Validates ChangeNotifier behavior: triggerSpecialBonus() calls notifyListeners()

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      int listenerCallCount = 0;
      gameState.addListener(() {
        listenerCallCount++;
      });

      // When
      gameState.triggerSpecialBonus();

      // Then
      expect(listenerCallCount, greaterThan(0));
    });

    test(
        'given level 1, when triggerSpecialBonus called, then bonus balls spawn above the peg field inside the playfield',
        () {
      // Given
      final gameState = GameState();
      addTearDown(gameState.dispose);
      gameState.startNewGame(level: 1);

      // When
      gameState.triggerSpecialBonus();

      // Then
      expect(gameState.activeBalls, hasLength(5));
      for (final ball in gameState.activeBalls) {
        // Above the first peg row (pegs start below launchChannelEndY)
        expect(ball.position.y, lessThan(GameConstants.launchChannelEndY));
        // Inside the playfield walls, not in the launch channel
        expect(ball.position.x,
            greaterThan(GameConstants.fieldLeftBoundaryX + ball.radius));
        expect(ball.position.x,
            lessThan(GameConstants.fieldRightBoundaryX - ball.radius));
      }
    });

    test(
        'given level 20, when triggerSpecialBonus called, then all 15 bonus balls spawn at distinct positions inside the playfield',
        () {
      // Given
      final gameState = GameState();
      addTearDown(gameState.dispose);
      gameState.startNewGame(level: 20);

      // When
      gameState.triggerSpecialBonus();

      // Then
      final xs = gameState.activeBalls.map((b) => b.position.x).toSet();
      expect(gameState.activeBalls, hasLength(15));
      expect(xs, hasLength(15));
      for (final ball in gameState.activeBalls) {
        expect(ball.position.y, lessThan(GameConstants.launchChannelEndY));
        expect(ball.position.x,
            greaterThan(GameConstants.fieldLeftBoundaryX + ball.radius));
        expect(ball.position.x,
            lessThan(GameConstants.fieldRightBoundaryX - ball.radius));
      }
    });
  });

  group('Fever -', () {
    // The fever is the bonus's second half: for feverSeconds of play after
    // the bonus triggers every slot pays feverMultiplier times its value.
    // These tests drive it directly, as the game loop and the scoring tool do
    late GameState gameState;

    setUp(() {
      gameState = GameState()..startNewGame(level: 1);
    });

    tearDown(() => gameState.dispose());

    test('before the bonus there is no fever and a slot pays its value', () {
      final slot = gameState.currentLevel!.slots.first;

      expect(gameState.feverActive, isFalse);
      expect(gameState.feverRemaining, 0.0);
      expect(gameState.scoreLanding(slot), slot.pointValue);
      expect(gameState.score, slot.pointValue);
      expect(gameState.feverPoints, 0);
    });

    test('the bonus starts the fever, and a landing pays the multiple', () {
      final slot = gameState.currentLevel!.slots[3];

      gameState.triggerSpecialBonus();

      expect(gameState.feverActive, isTrue);
      expect(gameState.feverRemaining, 1.0);
      final points = gameState.scoreLanding(slot);
      expect(points, slot.pointValue * GameConstants.feverMultiplier);
      expect(gameState.score, points);
      expect(gameState.feverPoints, points - slot.pointValue);
    });

    test('the fever ends after its set length of play, and pays no more', () {
      final slot = gameState.currentLevel!.slots[3];
      gameState.triggerSpecialBonus();

      gameState.updateFever(GameConstants.feverSeconds / 2);
      expect(gameState.feverRemaining, closeTo(0.5, 1e-9));
      expect(gameState.feverActive, isTrue);

      gameState.updateFever(GameConstants.feverSeconds / 2 + 0.01);
      expect(gameState.feverActive, isFalse);
      expect(gameState.feverRemaining, 0.0);
      expect(gameState.scoreLanding(slot), slot.pointValue);
    });

    test('the last ball landing ends a fever that has time left', () {
      gameState.triggerSpecialBonus();
      for (final ball in gameState.activeBalls) {
        gameState.removeBall(ball);
      }
      while (gameState.ballsRemaining > 0) {
        final ball = Ball(position: Vector2(200, 300));
        gameState.launchBall(ball);
        gameState.removeBall(ball);
      }

      expect(gameState.phase, GamePhase.gameOver);
      expect(gameState.feverActive, isFalse);
      expect(gameState.feverRemaining, 0.0);
    });

    test('Restart ends the fever and takes back what it paid', () {
      gameState.triggerSpecialBonus();
      gameState.scoreLanding(gameState.currentLevel!.slots[0]);

      gameState.resetLevel();

      expect(gameState.feverActive, isFalse);
      expect(gameState.feverPoints, 0);
    });

    test('a new level ends the fever and starts its tally again', () {
      gameState.triggerSpecialBonus();
      gameState.scoreLanding(gameState.currentLevel!.slots[0]);

      gameState.nextLevel();

      expect(gameState.feverActive, isFalse);
      expect(gameState.feverPoints, 0);
    });
  });

  group('Level Progression -', () {
    test(
        'given GameState on level 1, when nextLevel called, then level increments to 2',
        () {
      /// Validates nextLevel() increments currentLevelNumber

      // Given
      final gameState = GameState();
      gameState.startNewGame(level: 1);
      expect(gameState.currentLevelNumber, equals(1));

      // When
      gameState.nextLevel();

      // Then
      expect(gameState.currentLevelNumber, equals(2));
    });

    test('given GameState, when nextLevel called, then new level loaded', () {
      /// Validates nextLevel() loads a new Level instance

      // Given
      final gameState = GameState();
      gameState.startNewGame(level: 1);
      final oldLevel = gameState.currentLevel;

      // When
      gameState.nextLevel();

      // Then - new level instance loaded
      expect(gameState.currentLevel, isNotNull);
      expect(gameState.currentLevel, isNot(same(oldLevel)));
    });

    test(
        'given GameState, when nextLevel called, then balls reset to totalBalls',
        () {
      /// Validates nextLevel() resets ballsRemaining for new level

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      // Launch some balls
      gameState.launchBall(Ball(position: Vector2(200, 300)));
      gameState.launchBall(Ball(position: Vector2(210, 300)));
      expect(gameState.ballsRemaining, lessThan(gameState.totalBalls));

      // When
      gameState.nextLevel();

      // Then
      expect(gameState.ballsRemaining, equals(gameState.totalBalls));
      expect(gameState.ballsRemaining, equals(20));
    });

    test(
        'given a ball in play, when loadLevel called, then no ball is carried onto the new level',
        () {
      /// A ball left in activeBalls would drain through the new level's pegs
      /// and score there, and it blocks the launcher while it is in play
      // Given
      final gameState = GameState();
      addTearDown(gameState.dispose);
      gameState.startNewGame();
      gameState.launchBall(Ball(position: Vector2(200, 300)));
      expect(gameState.activeBalls, hasLength(1));

      // When
      gameState.loadLevel(3);

      // Then
      expect(gameState.activeBalls, isEmpty);
      expect(gameState.canLaunchBall, isTrue);
    });

    test(
        'given a ball in play, when nextLevel called, then no ball is carried onto the new level',
        () {
      // Given
      final gameState = GameState();
      addTearDown(gameState.dispose);
      gameState.startNewGame();
      gameState.launchBall(Ball(position: Vector2(200, 300)));

      // When
      gameState.nextLevel();

      // Then
      expect(gameState.activeBalls, isEmpty);
      expect(gameState.canLaunchBall, isTrue);
    });

    test('given GameState, when nextLevel called, then phase set to ready', () {
      /// Validates nextLevel() resets phase to ready for new level

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      gameState.updatePhase(GamePhase.playing);

      // When
      gameState.nextLevel();

      // Then
      expect(gameState.phase, equals(GamePhase.ready));
    });

    test(
        'given GameState, when nextLevel called, then specialBonusTriggered reset',
        () {
      /// Validates nextLevel() resets bonus trigger flag for new level

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      gameState.triggerSpecialBonus();
      expect(gameState.specialBonusTriggered, isTrue);

      // When
      gameState.nextLevel();

      // Then
      expect(gameState.specialBonusTriggered, isFalse);
    });
  });

  group('Game Over Conditions -', () {
    test(
        'given GameState with balls remaining, when checked, then isGameOver returns false',
        () {
      /// Validates game over condition: false when ballsRemaining > 0

      // Given
      final gameState = GameState();
      gameState.startNewGame();

      // When / Then
      expect(gameState.ballsRemaining, greaterThan(0));
      expect(gameState.isGameOver, isFalse);
    });

    test(
        'given GameState with active balls, when checked, then isGameOver returns false',
        () {
      /// Validates game over condition: false when activeBalls not empty

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      gameState.launchBall(Ball(position: Vector2(200, 300)));

      // When / Then
      expect(gameState.activeBalls, isNotEmpty);
      expect(gameState.isGameOver, isFalse);
    });

    test(
        'given GameState with no balls and no active balls, when checked, then isGameOver returns true',
        () {
      /// Validates game over condition: true when ballsRemaining <= 0 AND activeBalls.isEmpty

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      gameState.singleBallLaunch = false; // these launches overlap
      // Launch and remove all balls
      for (int i = 0; i < 20; i++) {
        final ball = Ball(position: Vector2(200.0 + i, 300));
        gameState.launchBall(ball);
        if (i < 19) gameState.updatePhase(GamePhase.ready);
      }
      final ballsToRemove = List.from(gameState.activeBalls);
      for (final ball in ballsToRemove) {
        gameState.removeBall(ball);
      }

      // When / Then
      expect(gameState.ballsRemaining, equals(0));
      expect(gameState.activeBalls, isEmpty);
      expect(gameState.isGameOver, isTrue);
    });

    test(
        'given GameState game over, when canLaunchBall checked, then returns false',
        () {
      /// Validates canLaunchBall: false when game over (ballsRemaining <= 0)

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      gameState.singleBallLaunch = false; // these launches overlap
      // Exhaust all balls
      for (int i = 0; i < 20; i++) {
        final ball = Ball(position: Vector2(200.0 + i, 300));
        gameState.launchBall(ball);
        if (i < 19) gameState.updatePhase(GamePhase.ready);
      }
      final ballsToRemove = List.from(gameState.activeBalls);
      for (final ball in ballsToRemove) {
        gameState.removeBall(ball);
      }

      // When / Then
      expect(gameState.isGameOver, isTrue);
      expect(gameState.canLaunchBall, isFalse);
    });
  });

  group('Reset Functionality -', () {
    test(
        'given GameState with hit pegs, when resetLevel called, then level state resets',
        () {
      /// Validates resetLevel() calls currentLevel.reset()

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      // Level should exist after startNewGame
      expect(gameState.currentLevel, isNotNull);

      // When
      gameState.resetLevel();

      // Then - level reset() was called (we can't directly verify but state should be reset)
      expect(gameState.phase, equals(GamePhase.ready));
      expect(gameState.specialBonusTriggered, isFalse);
    });

    test(
        'given GameState with active balls, when resetLevel called, then activeBalls cleared',
        () {
      /// Validates resetLevel() clears all active balls

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      gameState.singleBallLaunch = false; // these launches overlap
      gameState.launchBall(Ball(position: Vector2(200, 300)));
      gameState.updatePhase(GamePhase.ready);
      gameState.launchBall(Ball(position: Vector2(210, 300)));
      expect(gameState.activeBalls.length, equals(2));

      // When
      gameState.resetLevel();

      // Then
      expect(gameState.activeBalls, isEmpty);
    });

    test(
        'given GameState with used balls, when resetLevel called, then ballsRemaining reset to totalBalls',
        () {
      /// Validates resetLevel() restores full ball count

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      gameState.launchBall(Ball(position: Vector2(200, 300)));
      expect(gameState.ballsRemaining, lessThan(gameState.totalBalls));

      // When
      gameState.resetLevel();

      // Then
      expect(gameState.ballsRemaining, equals(gameState.totalBalls));
      expect(gameState.ballsRemaining, equals(20));
    });

    test(
        'given GameState with listener, when resetLevel called, then notifyListeners triggered',
        () {
      /// Validates ChangeNotifier behavior: resetLevel() calls notifyListeners()

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      int listenerCallCount = 0;
      gameState.addListener(() {
        listenerCallCount++;
      });

      // When
      gameState.resetLevel();

      // Then
      expect(listenerCallCount, greaterThan(0));
    });

    test(
        'given GameState with floating texts and confetti, when resetLevel called, then effects are cleared',
        () {
      // Given
      final gameState = GameState();
      addTearDown(gameState.dispose);
      gameState.startNewGame(level: 1);
      gameState.addFloatingText(
          '+50', const Offset(100, 100), const Color(0xFFFFFFFF));
      gameState.spawnConfetti(Vector2(200, 300), 10);
      gameState.triggerSpecialBonus();
      expect(gameState.floatingTexts, isNotEmpty);
      expect(gameState.confettiParticles, isNotEmpty);
      expect(gameState.ballCountHighlighted, isTrue);

      // When
      gameState.resetLevel();

      // Then
      expect(gameState.floatingTexts, isEmpty);
      expect(gameState.confettiParticles, isEmpty);
      expect(gameState.ballCountHighlighted, isFalse);
      expect(gameState.bonusOverlayOpacity, 0.0);
    });

    test(
        'given GameState with floating texts, when a new game starts, then effects are cleared',
        () {
      // Given
      final gameState = GameState();
      addTearDown(gameState.dispose);
      gameState.startNewGame(level: 1);
      gameState.addFloatingText(
          '+50', const Offset(100, 100), const Color(0xFFFFFFFF));

      // When
      gameState.startNewGame(level: 2);

      // Then
      expect(gameState.floatingTexts, isEmpty);
    });
  });

  group('Phase Transitions -', () {
    test('given GameState, when updatePhase called, then phase changes', () {
      /// Validates direct phase update via updatePhase()

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      expect(gameState.phase, equals(GamePhase.ready));

      // When
      gameState.updatePhase(GamePhase.playing);

      // Then
      expect(gameState.phase, equals(GamePhase.playing));
    });

    test(
        'given GameState with listener, when updatePhase called, then notifyListeners triggered',
        () {
      /// Validates ChangeNotifier behavior: updatePhase() calls notifyListeners()

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      int listenerCallCount = 0;
      gameState.addListener(() {
        listenerCallCount++;
      });

      // When
      gameState.updatePhase(GamePhase.levelComplete);

      // Then
      expect(listenerCallCount, greaterThan(0));
    });
  });

  group('Pause and Resume -', () {
    test(
        'given GameState playing, when pauseGame called, then phase changes to ready',
        () {
      /// Validates pause functionality changes phase to ready (simple pause implementation)

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      gameState.updatePhase(GamePhase.playing);

      // When
      gameState.pauseGame();

      // Then
      expect(gameState.phase, equals(GamePhase.ready));
    });

    test(
        'given GameState paused with a ball in play, when canLaunchBall checked, then returns false',
        () {
      // Given
      final gameState = GameState();
      addTearDown(gameState.dispose);
      gameState.startNewGame();
      gameState.launchBall(Ball(position: Vector2(200, 300)));

      // When
      gameState.pauseGame();

      // Then: phase is ready (paused) but a ball is still active
      expect(gameState.phase, equals(GamePhase.ready));
      expect(gameState.canLaunchBall, isFalse);
    });

    test(
        'given single-ball launch turned off and GameState paused with a ball in play, when canLaunchBall checked, then returns false',
        () {
      // Pause used to be the only way to launch a second ball with the
      // setting off. Since #39 the setting allows it during play, and pause
      // stops launches in both modes
      // Given
      final gameState = GameState();
      addTearDown(gameState.dispose);
      gameState.singleBallLaunch = false;
      gameState.startNewGame();
      gameState.launchBall(Ball(position: Vector2(200, 300)));

      // When
      gameState.pauseGame();

      // Then
      expect(gameState.canLaunchBall, isFalse);
    });

    test(
        'given GameState paused with active balls, when resumeGame called, then phase changes to playing',
        () {
      /// Validates resume functionality restores playing phase when balls are active

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      gameState.launchBall(Ball(position: Vector2(200, 300)));
      gameState.pauseGame();
      expect(gameState.activeBalls, isNotEmpty);

      // When
      gameState.resumeGame();

      // Then
      expect(gameState.phase, equals(GamePhase.playing));
    });

    test(
        'given GameState paused with no active balls, when resumeGame called, then phase unchanged',
        () {
      /// Validates resume guard condition: only resume if activeBalls not empty

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      gameState.pauseGame();
      expect(gameState.activeBalls, isEmpty);
      expect(gameState.phase, equals(GamePhase.ready));

      // When
      gameState.resumeGame();

      // Then - phase stays ready (no active balls to resume)
      expect(gameState.phase, equals(GamePhase.ready));
    });

    test(
        'given GameState, when pauseGame called with listener, then notifyListeners triggered',
        () {
      /// Validates ChangeNotifier behavior: pauseGame() calls notifyListeners()

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      gameState.updatePhase(GamePhase.playing);
      int listenerCallCount = 0;
      gameState.addListener(() {
        listenerCallCount++;
      });

      // When
      gameState.pauseGame();

      // Then
      expect(listenerCallCount, greaterThan(0));
    });

    test(
        'given GameState, when resumeGame called with listener, then notifyListeners triggered',
        () {
      /// Validates ChangeNotifier behavior: resumeGame() calls notifyListeners()

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      gameState.launchBall(Ball(position: Vector2(200, 300)));
      gameState.pauseGame();
      int listenerCallCount = 0;
      gameState.addListener(() {
        listenerCallCount++;
      });

      // When
      gameState.resumeGame();

      // Then
      expect(listenerCallCount, greaterThan(0));
    });
  });

  group('Slot Lighting -', () {
    /// A slot lights when a ball lands in it and fades over a time that goes
    /// by its value. The light is a transient effect: restart and level
    /// change put it out.
    late GameState state;

    setUp(() {
      state = GameState()..startNewGame();
    });

    tearDown(() => state.dispose());

    test('given a slot at rest, when a ball lands, then it is fully lit', () {
      final slot = state.currentLevel!.slots.first;
      expect(state.slotsLit, isFalse);

      state.lightSlot(slot);

      expect(slot.glow, 1.0);
      expect(state.slotsLit, isTrue);
    });

    test(
        'given lit slots, when time passes, then a 2000 slot outlasts a 50 slot and both go out',
        () {
      final high = state.currentLevel!.slots
          .firstWhere((slot) => slot.pointValue == 2000);
      final low =
          state.currentLevel!.slots.firstWhere((slot) => slot.pointValue == 50);
      state.lightSlot(high);
      state.lightSlot(low);

      state.updateSlotLights(0.2);
      expect(low.glow, lessThan(high.glow));
      expect(low.glow, greaterThan(0.0));

      state.updateSlotLights(0.3);
      expect(low.glow, 0.0);
      expect(high.glow, greaterThan(0.0));

      state.updateSlotLights(1.0);
      expect(high.glow, 0.0);
      expect(state.slotsLit, isFalse);
    });

    test('given a lit slot, when the level is restarted, then the light is out',
        () {
      final slot = state.currentLevel!.slots.first;
      state.lightSlot(slot);

      state.resetLevel();

      expect(slot.glow, 0.0);
      expect(state.slotsLit, isFalse);
    });

    test('given a lit slot, when the level changes, then nothing is lit', () {
      state.lightSlot(state.currentLevel!.slots.first);

      state.loadLevel(2);

      expect(state.slotsLit, isFalse);
    });
  });

  group('Launch Modes -', () {
    /// One ball at a time is the default. With the setting off the player may
    /// launch while balls are in play, but never while the game is paused or
    /// while the launcher is still carrying the last ball up its channel.
    late GameState state;

    setUp(() {
      state = GameState()..startNewGame();
    });

    Ball ball() => Ball(position: Vector2(200, 100));

    test(
        'given one ball at a time, when a ball is in play, then no other can be launched, paused or not',
        () {
      state.launchBall(ball());

      expect(state.canLaunchBall, isFalse);
      state.pauseGame();
      expect(state.canLaunchBall, isFalse);
    });

    test(
        'given many balls allowed, when a ball is in play, then another can be launched without pausing',
        () {
      state.singleBallLaunch = false;
      state.launchBall(ball());
      expect(state.phase, GamePhase.playing);

      expect(state.canLaunchBall, isTrue);
      state.launchBall(ball());

      expect(state.activeBalls, hasLength(2));
      expect(state.ballsRemaining, 18);
    });

    test(
        'given many balls allowed, when the game is paused, then no ball can be launched until it is resumed',
        () {
      state.singleBallLaunch = false;
      state.launchBall(ball());

      state.pauseGame();
      expect(state.isPaused, isTrue);
      expect(state.canLaunchBall, isFalse);
      state.launchBall(ball());
      expect(state.activeBalls, hasLength(1));

      state.resumeGame();
      expect(state.isPaused, isFalse);
      expect(state.canLaunchBall, isTrue);
    });

    test(
        'given many balls allowed, when the launcher is still carrying a ball, then the next launch waits',
        () {
      state.singleBallLaunch = false;
      state.launchBall(ball());

      state.launcherBusy = true;
      expect(state.canLaunchBall, isFalse);

      state.launcherBusy = false;
      expect(state.canLaunchBall, isTrue);
    });

    test(
        'given many balls allowed, when the last ball has been launched, then no more can be',
        () {
      state.singleBallLaunch = false;
      for (int i = 0; i < 20; i++) {
        state.launchBall(ball());
      }

      expect(state.ballsRemaining, 0);
      expect(state.canLaunchBall, isFalse);
    });

    test(
        'given a paused game with a busy launcher, when the level is restarted or changed, then both are cleared',
        () {
      state.launchBall(ball());
      state.pauseGame();
      state.launcherBusy = true;

      state.resetLevel();
      expect(state.isPaused, isFalse);
      expect(state.launcherBusy, isFalse);
      expect(state.canLaunchBall, isTrue);

      state.launchBall(ball());
      state.pauseGame();
      state.launcherBusy = true;
      state.loadLevel(2);
      expect(state.isPaused, isFalse);
      expect(state.launcherBusy, isFalse);
    });
  });

  group('ChangeNotifier Behavior -', () {
    test(
        'given GameState with listener, when loadLevel called, then notifyListeners triggered',
        () {
      /// Validates ChangeNotifier behavior: loadLevel() calls notifyListeners()

      // Given
      final gameState = GameState();
      int listenerCallCount = 0;
      gameState.addListener(() {
        listenerCallCount++;
      });

      // When
      gameState.loadLevel(1);

      // Then
      expect(listenerCallCount, greaterThan(0));
    });

    test(
        'given GameState with multiple listeners, when state changes, then all listeners notified',
        () {
      /// Validates multiple listeners can be attached and all receive notifications

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      int listener1CallCount = 0;
      int listener2CallCount = 0;
      gameState.addListener(() {
        listener1CallCount++;
      });
      gameState.addListener(() {
        listener2CallCount++;
      });

      // When
      gameState.addScore(100);

      // Then - both listeners should be called
      expect(listener1CallCount, greaterThan(0));
      expect(listener2CallCount, greaterThan(0));
    });

    test(
        'given GameState with listener removed, when state changes, then removed listener not called',
        () {
      /// Validates listener removal works correctly

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      int listenerCallCount = 0;
      void listener() {
        listenerCallCount++;
      }

      gameState.addListener(listener);
      gameState.addScore(50); // Trigger once
      final initialCallCount = listenerCallCount;

      // When - remove listener and trigger again
      gameState.removeListener(listener);
      gameState.addScore(50);

      // Then - call count should not increase
      expect(listenerCallCount, equals(initialCallCount));
    });
  });

  group('Bonus Screen Auto-Dismiss -', () {
    test(
        'given bonus triggered, when 2.5 seconds elapse, then bonus flag resets',
        () async {
      /// Validates bonus overlay auto-dismisses after 2.5 seconds

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      gameState.triggerSpecialBonus();
      expect(gameState.specialBonusTriggered, isTrue);
      expect(gameState.bonusOverlayOpacity, equals(1.0));

      // When - wait 2.6 seconds (past 2.5s timer)
      await Future.delayed(const Duration(milliseconds: 2600));

      // Then
      expect(gameState.specialBonusTriggered, isFalse);
      expect(gameState.bonusOverlayOpacity, equals(0.0));
    });

    test(
        'given bonus triggered, when less than 2 seconds elapse, then bonus still visible',
        () async {
      /// Validates bonus overlay stays visible during timer period

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      gameState.triggerSpecialBonus();

      // When - wait 1 second (less than 2.5s timer)
      await Future.delayed(const Duration(milliseconds: 1000));

      // Then - bonus still visible
      expect(gameState.specialBonusTriggered, isTrue);
      expect(gameState.bonusOverlayOpacity, equals(1.0));
    });

    test(
        'given bonus triggered twice in quick succession, when timer runs, then only one dismissal occurs',
        () async {
      /// Validates timer cancellation prevents multiple dismissals
      /// Second trigger should cancel first timer and start new one

      // Given
      final gameState = GameState();
      gameState.startNewGame();

      gameState.triggerSpecialBonus();
      await Future.delayed(const Duration(milliseconds: 500));

      // Reset bonus flag to allow second trigger
      gameState.resetLevel();
      gameState.startNewGame();

      gameState
          .triggerSpecialBonus(); // Trigger again (should cancel first timer)

      // When - wait 2.6 seconds from SECOND trigger
      await Future.delayed(const Duration(milliseconds: 2600));

      // Then - bonus dismissed only once
      expect(gameState.specialBonusTriggered, isFalse);
      expect(gameState.bonusOverlayOpacity, equals(0.0));
    });

    test(
        'given bonus triggered, when resetLevel called, then timer cancelled and bonus cleared',
        () {
      /// Validates resetLevel() cancels pending bonus timer

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      gameState.triggerSpecialBonus();
      expect(gameState.specialBonusTriggered, isTrue);

      // When
      gameState.resetLevel();

      // Then - bonus cleared immediately
      expect(gameState.specialBonusTriggered, isFalse);
      expect(gameState.bonusOverlayOpacity, equals(0.0));
    });

    test(
        'given bonus triggered, when GameState disposed, then timer cancelled without error',
        () {
      /// Validates dispose() properly cleans up timer

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      gameState.triggerSpecialBonus();

      // When - dispose should not throw
      expect(() => gameState.dispose(), returnsNormally);
    });

    test(
        'given bonus triggered, when dismissed by timer, then notifyListeners triggered',
        () async {
      /// Validates ChangeNotifier notification on auto-dismiss

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      int listenerCallCount = 0;
      gameState.addListener(() {
        listenerCallCount++;
      });

      final callCountBeforeBonus = listenerCallCount;
      gameState.triggerSpecialBonus();
      final callCountAfterBonus = listenerCallCount;

      // When - wait for auto-dismiss
      await Future.delayed(const Duration(milliseconds: 2600));

      // Then - listener called on both trigger and dismiss
      expect(callCountAfterBonus,
          greaterThan(callCountBeforeBonus)); // Called on trigger
      expect(listenerCallCount,
          greaterThan(callCountAfterBonus)); // Called on auto-dismiss
    });
  });

  group('Visual Feedback -', () {
    test(
        'given GameState, when addFloatingText called, then floating text added to list',
        () {
      /// Validates addFloatingText() adds text to floatingTexts list

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      expect(gameState.floatingTexts, isEmpty);

      // When
      gameState.addFloatingText(
        '+100',
        const Offset(100, 100),
        const Color(0xFFFFFFFF),
      );

      // Then
      expect(gameState.floatingTexts.length, equals(1));
      expect(gameState.floatingTexts.first.text, equals('+100'));
    });

    test(
        'given GameState with floating text, when updateFloatingTexts called with time, then texts updated',
        () {
      /// Validates updateFloatingTexts() updates text animations

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      gameState.addFloatingText(
        '+100',
        const Offset(100, 100),
        const Color(0xFFFFFFFF),
      );
      final initialTexts = gameState.floatingTexts.length;

      // When - update with small time delta
      gameState.updateFloatingTexts(0.5);

      // Then - text still exists (not expired yet)
      expect(gameState.floatingTexts.length, equals(initialTexts));
    });

    test(
        'given GameState with expired floating text, when updateFloatingTexts called, then expired texts removed',
        () {
      /// Validates updateFloatingTexts() removes expired texts

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      gameState.addFloatingText(
        '+100',
        const Offset(100, 100),
        const Color(0xFFFFFFFF),
      );
      expect(gameState.floatingTexts.length, equals(1));

      // When - update with time beyond duration (1.6s > 1.5s)
      gameState.updateFloatingTexts(1.6);

      // Then - text removed
      expect(gameState.floatingTexts, isEmpty);
    });

    test(
        'given GameState, when spawnConfetti called, then correct number of particles created',
        () {
      /// Validates spawnConfetti() creates requested number of particles

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      expect(gameState.confettiParticles, isEmpty);

      // When
      gameState.spawnConfetti(Vector2(200, 300), 50);

      // Then - 50 particles created
      expect(gameState.confettiParticles.length, equals(50));
    });

    test(
        'given GameState with confetti, when updateConfetti called with time, then particles updated',
        () {
      /// Validates updateConfetti() updates particle physics

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      gameState.spawnConfetti(Vector2(200, 300), 10);
      final initialParticles = gameState.confettiParticles.length;

      // When - update with small time delta
      gameState.updateConfetti(0.5);

      // Then - particles still exist (not expired yet)
      expect(gameState.confettiParticles.length, equals(initialParticles));
    });

    test(
        'given GameState with expired confetti, when updateConfetti called, then expired particles removed',
        () {
      /// Validates updateConfetti() removes expired particles

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      gameState.spawnConfetti(Vector2(200, 300), 10);
      expect(gameState.confettiParticles.length, equals(10));

      // When - update with time beyond maxLifetime (2.5s > 2.0s)
      gameState.updateConfetti(2.5);

      // Then - all particles removed
      expect(gameState.confettiParticles, isEmpty);
    });

    test(
        'given GameState, when ball counter highlight triggered, then ballCountHighlighted is true',
        () {
      /// Validates triggerSpecialBonus() activates ball counter highlight

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      expect(gameState.ballCountHighlighted, isFalse);

      // When
      gameState.triggerSpecialBonus();

      // Then
      expect(gameState.ballCountHighlighted, isTrue);
    });

    test(
        'given GameState with ball counter highlight, when timer expires, then highlight deactivates',
        () {
      /// Validates updateBallCountHighlight() deactivates after duration

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      gameState.triggerSpecialBonus();
      expect(gameState.ballCountHighlighted, isTrue);

      // When - update beyond highlight duration (1.1s > 1.0s)
      gameState.updateBallCountHighlight(1.1);

      // Then
      expect(gameState.ballCountHighlighted, isFalse);
    });

    test(
        'given GameState with ball counter highlight, when timer running, then highlight remains active',
        () {
      /// Validates updateBallCountHighlight() keeps highlight during timer

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      gameState.triggerSpecialBonus();
      expect(gameState.ballCountHighlighted, isTrue);

      // When - update within duration (0.5s < 1.0s)
      gameState.updateBallCountHighlight(0.5);

      // Then
      expect(gameState.ballCountHighlighted, isTrue);
    });

    test(
        'given GameState with listener, when addFloatingText called, then notifyListeners triggered',
        () {
      /// Validates ChangeNotifier behavior: addFloatingText() calls notifyListeners()

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      int listenerCallCount = 0;
      gameState.addListener(() {
        listenerCallCount++;
      });

      // When
      gameState.addFloatingText(
        '+100',
        const Offset(100, 100),
        const Color(0xFFFFFFFF),
      );

      // Then
      expect(listenerCallCount, greaterThan(0));
    });

    test(
        'given GameState with listener, when spawnConfetti called, then notifyListeners triggered',
        () {
      /// Validates ChangeNotifier behavior: spawnConfetti() calls notifyListeners()

      // Given
      final gameState = GameState();
      gameState.startNewGame();
      int listenerCallCount = 0;
      gameState.addListener(() {
        listenerCallCount++;
      });

      // When
      gameState.spawnConfetti(Vector2(200, 300), 50);

      // Then
      expect(listenerCallCount, greaterThan(0));
    });
  });

  group('Level Score Accounting -', () {
    test(
        'given a new game, when points are scored, then levelScore equals score',
        () {
      // Given
      final gameState = GameState();
      addTearDown(gameState.dispose);
      gameState.startNewGame(level: 1);

      // When
      gameState.addScore(500);

      // Then
      expect(gameState.score, equals(500));
      expect(gameState.levelScore, equals(500));
    });

    test(
        'given points scored on level 1, when nextLevel called, then score carries over and levelScore restarts at 0',
        () {
      // Given
      final gameState = GameState();
      addTearDown(gameState.dispose);
      gameState.startNewGame(level: 1);
      gameState.addScore(12000);

      // When
      gameState.nextLevel();

      // Then
      expect(gameState.score, equals(12000));
      expect(gameState.levelScore, equals(0));

      // And when more points are scored on level 2
      gameState.addScore(9000);
      expect(gameState.score, equals(21000));
      expect(gameState.levelScore, equals(9000));
    });

    test(
        'given points scored on level 2 of a run, when resetLevel called, then score returns to the level-start total',
        () {
      // Given
      final gameState = GameState();
      addTearDown(gameState.dispose);
      gameState.startNewGame(level: 1);
      gameState.addScore(12000);
      gameState.nextLevel();
      gameState.addScore(9000);

      // When
      gameState.resetLevel();

      // Then
      expect(gameState.score, equals(12000));
      expect(gameState.levelScore, equals(0));
    });

    test(
        'given a finished run, when startNewGame called, then score and levelScore are 0',
        () {
      // Given
      final gameState = GameState();
      addTearDown(gameState.dispose);
      gameState.startNewGame(level: 1);
      gameState.addScore(12000);
      gameState.nextLevel();

      // When
      gameState.startNewGame(level: 3);

      // Then
      expect(gameState.score, equals(0));
      expect(gameState.levelScore, equals(0));
    });
  });

  /// A tulip pays out balls for a ball it catches (#114), and is closed by
  /// whatever ends the round or the level, like the other effects.
  group('Tulip payout -', () {
    late GameState gameState;

    setUp(() => gameState = GameState()..startNewGame(level: 3));
    tearDown(() => gameState.dispose());

    Tulip openTulip() {
      final tulip = gameState.currentLevel!.tulips.first;
      tulip.triggerPin.timesStruck++;
      tulip.update(0.0);
      return tulip;
    }

    test(
        'given a catch, then the tulip pays its balls with a gold popup over it',
        () {
      final tulip = gameState.currentLevel!.tulips.first;
      var notified = 0;
      gameState.addListener(() => notified++);

      gameState.payTulip(tulip);

      expect(gameState.ballsRemaining,
          GameConstants.ballsPerRound + GameConstants.tulipPayoutBalls);
      expect(gameState.tulipBalls, GameConstants.tulipPayoutBalls);
      expect(gameState.ballCountHighlighted, isTrue);
      final popup = gameState.floatingTexts.single;
      expect(popup.text, '+${GameConstants.tulipPayoutBalls} balls');
      expect(popup.color, GameConstants.bonusBallColor);
      expect(popup.startPosition.dx, tulip.position.x);
      expect(popup.startPosition.dy, lessThan(tulip.position.y));
      expect(notified, greaterThan(0));
    });

    test(
        'given a tulip open, when the level restarts, then it is closed and the payout forgotten',
        () {
      final tulip = openTulip();
      gameState.payTulip(tulip);
      final again = openTulip();

      gameState.resetLevel();

      expect(again.isOpen, isFalse);
      expect(gameState.tulipBalls, 0);
    });

    test(
        'given a payout, when the next level loads, then the payout is forgotten',
        () {
      gameState.payTulip(gameState.currentLevel!.tulips.first);

      gameState.nextLevel();

      expect(gameState.tulipBalls, 0);
    });

    test('given a tulip open, when the last ball leaves play, then it closes',
        () {
      final ball = Ball(position: Vector2(100, 100));
      for (int i = 0; i < GameConstants.ballsPerRound; i++) {
        gameState.launchBall(ball);
        if (i < GameConstants.ballsPerRound - 1) gameState.removeBall(ball);
      }
      final tulip = openTulip();

      gameState.removeBall(ball);

      expect(gameState.phase, GamePhase.gameOver);
      expect(tulip.isOpen, isFalse);
    });
  });
}
