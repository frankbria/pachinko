import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';
import 'package:vector_math/vector_math_64.dart';
import 'package:pachinko_game/models/game_settings.dart';
import 'package:pachinko_game/screens/game_screen.dart';
import 'package:pachinko_game/widgets/round_summary_panel.dart';
import 'package:pachinko_game/services/game_manager.dart';
import 'package:pachinko_game/models/game_state.dart';
import 'package:pachinko_game/models/ball.dart';
import 'package:pachinko_game/models/ball_landing.dart';
import 'package:pachinko_game/models/ball_launcher.dart';
import 'package:pachinko_game/widgets/pachinko_board.dart';
import 'package:pachinko_game/utils/constants.dart';

// Reuse mocks from menu_screen_test
import 'menu_screen_test.mocks.dart';

void main() {
  late MockGameManager mockGameManager;
  late MockGameState mockGameState;
  late MockBallLauncher mockBallLauncher;

  setUp(() {
    mockGameManager = MockGameManager();
    mockGameState = MockGameState();
    mockBallLauncher = MockBallLauncher();

    // Stub GameManager properties
    when(mockGameManager.gameState).thenReturn(mockGameState);
    when(mockGameManager.ballLauncher).thenReturn(mockBallLauncher);
    // No first-round hint: those are tested in first_round_hints_test.dart
    when(mockGameManager.showsLaunchHint).thenReturn(false);
    when(mockGameManager.settings).thenReturn(const GameSettings());
    when(mockGameManager.lastLanding).thenReturn(ValueNotifier(null));
    when(mockGameManager.prizePegHint).thenReturn(null);
    when(mockGameManager.nextLevelOpen).thenReturn(true);

    // Stub GameState properties with default values
    when(mockGameState.score).thenReturn(1000);
    when(mockGameState.ballsRemaining).thenReturn(15);
    when(mockGameState.currentLevel).thenReturn(null);
    // Read by the round summary at game over
    when(mockGameManager.roundIsNewBest).thenReturn(null);
    when(mockGameState.levelScore).thenReturn(1000);
    when(mockGameState.feverPoints).thenReturn(0);
    when(mockGameState.specialBonusTriggered).thenReturn(false);
    when(mockGameState.prizeWindowFraction).thenReturn(null);
    when(mockGameState.currentLevelNumber).thenReturn(3);
    when(mockGameState.daily).thenReturn(null);
    when(mockGameState.activeBalls).thenReturn([]);
    when(mockGameState.canLaunchBall).thenReturn(true);
    when(mockGameState.phase).thenReturn(GamePhase.ready);
    when(mockGameState.isGameOver).thenReturn(false);
    when(mockGameState.floatingTexts).thenReturn([]);
    when(mockGameState.confettiParticles).thenReturn([]);
    when(mockGameState.ballCountHighlighted).thenReturn(false);

    // Stub BallLauncher properties
    when(mockBallLauncher.phase).thenReturn(LaunchPhase.ready);
    when(mockBallLauncher.currentBall).thenReturn(null);
    when(mockBallLauncher.launchPower).thenReturn(0.0);
  });

  /// Widget test harness that wraps GameScreen with ChangeNotifierProvider<GameManager>
  ///
  /// Provides a Material app context with theme and Provider access for testing
  /// GameScreen widget interactions. GameScreen uses Consumer<GameManager> to access
  /// gameState, so the Provider must wrap MaterialApp to ensure all widgets have access.
  ///
  /// The [gameManager] parameter allows injection of a mocked GameManager for isolated
  /// widget testing. GameScreen's Consumer widgets will rebuild when GameManager or
  /// its nested gameState calls notifyListeners().
  Widget createTestWidget({required GameManager gameManager}) {
    return ChangeNotifierProvider<GameManager>.value(
      value: gameManager,
      child: const MaterialApp(
        home: GameScreen(),
      ),
    );
  }

  group('GameScreen HUD Display', () {
    /// GIVEN GameScreen is rendered with mocked GameState
    /// WHEN checking HUD display
    /// THEN GameScreen builds without errors
    testWidgets(
        'givenGameScreenRendered_whenCheckingDisplay_thenBuildsWithoutErrors',
        (WidgetTester tester) async {
      await tester.pumpWidget(createTestWidget(gameManager: mockGameManager));

      expect(find.byType(GameScreen), findsOneWidget);
    });

    /// GIVEN GameScreen is rendered with score=1000
    /// WHEN checking HUD score display
    /// THEN score "1000" is displayed in HUD
    ///
    /// Uses Consumer<GameManager> pattern where gameManager.gameState.score is accessed.
    /// Verifies find.text() locates score value from mocked GameState.
    testWidgets(
        'givenGameScreenWithScore1000_whenCheckingHUD_thenScoreDisplayed',
        (WidgetTester tester) async {
      await tester.pumpWidget(createTestWidget(gameManager: mockGameManager));

      expect(find.text('1000'), findsOneWidget);
      expect(find.text(GameStrings.score), findsOneWidget);
    });

    /// The header shows what the round summary shows: the points won on this
    /// level, not the total since the game started on an earlier level
    testWidgets(
        'given a second level after points on the first, then the header shows this level\'s points',
        (WidgetTester tester) async {
      when(mockGameState.score).thenReturn(15700);
      when(mockGameState.levelScore).thenReturn(8400);

      await tester.pumpWidget(createTestWidget(gameManager: mockGameManager));

      expect(find.text('8400'), findsOneWidget);
      expect(find.text('15700'), findsNothing);
    });

    /// GIVEN GameScreen is rendered with ballsRemaining=15
    /// WHEN checking HUD balls display
    /// THEN balls count "15" is displayed in HUD
    testWidgets(
        'givenGameScreenWithBalls15_whenCheckingHUD_thenBallsCountDisplayed',
        (WidgetTester tester) async {
      await tester.pumpWidget(createTestWidget(gameManager: mockGameManager));

      expect(find.text('15'), findsOneWidget);
      expect(find.text(GameStrings.ballsRemaining), findsOneWidget);
    });

    /// GIVEN GameScreen is rendered with currentLevelNumber=3
    /// WHEN checking HUD level display
    /// THEN level "3" is displayed in HUD
    testWidgets('givenGameScreenWithLevel3_whenCheckingHUD_thenLevelDisplayed',
        (WidgetTester tester) async {
      await tester.pumpWidget(createTestWidget(gameManager: mockGameManager));

      expect(find.text('3'), findsOneWidget);
      expect(find.text(GameStrings.level), findsOneWidget);
    });

    /// GIVEN GameScreen is rendered
    /// WHEN checking HUD icons
    /// THEN score, balls, and level icons are displayed
    testWidgets(
        'givenGameScreenRendered_whenCheckingHUDIcons_thenAllIconsDisplayed',
        (WidgetTester tester) async {
      await tester.pumpWidget(createTestWidget(gameManager: mockGameManager));

      expect(find.byIcon(Icons.star), findsOneWidget);
      expect(find.byIcon(Icons.sports_golf), findsOneWidget);
      expect(find.byIcon(Icons.layers), findsOneWidget);
    });
  });

  group('GameScreen PachinkoBoard Rendering', () {
    /// GIVEN GameScreen is rendered
    /// WHEN checking for PachinkoBoard widget
    /// THEN PachinkoBoard is present in widget tree
    ///
    /// Uses find.byType(PachinkoBoard) to verify custom widget rendered.
    testWidgets(
        'givenGameScreenRendered_whenCheckingBoard_thenPachinkoBoardPresent',
        (WidgetTester tester) async {
      await tester.pumpWidget(createTestWidget(gameManager: mockGameManager));

      expect(find.byType(PachinkoBoard), findsOneWidget);
    });

    /// GIVEN GameScreen is rendered
    /// WHEN checking widget structure
    /// THEN Scaffold and SafeArea are present
    testWidgets(
        'givenGameScreenRendered_whenCheckingStructure_thenScaffoldAndSafeAreaPresent',
        (WidgetTester tester) async {
      await tester.pumpWidget(createTestWidget(gameManager: mockGameManager));

      expect(find.byType(Scaffold), findsOneWidget);
      expect(find.byType(SafeArea), findsOneWidget);
    });
  });

  group('GameScreen Control Buttons', () {
    /// GIVEN GameScreen is rendered
    /// WHEN checking control buttons
    /// THEN back button is present
    testWidgets(
        'givenGameScreenRendered_whenCheckingControls_thenBackButtonPresent',
        (WidgetTester tester) async {
      await tester.pumpWidget(createTestWidget(gameManager: mockGameManager));

      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    });

    /// GIVEN GameScreen is rendered
    /// WHEN checking control buttons
    /// THEN reset button is present
    testWidgets(
        'givenGameScreenRendered_whenCheckingControls_thenResetButtonPresent',
        (WidgetTester tester) async {
      await tester.pumpWidget(createTestWidget(gameManager: mockGameManager));

      expect(find.byIcon(Icons.restart_alt), findsOneWidget);
    });

    /// GIVEN GameScreen is rendered with phase=ready
    /// WHEN user taps reset button
    /// THEN GameManager.resetGame is called
    testWidgets(
        'givenGameScreenRendered_whenUserTapsResetButton_thenResetGameCalled',
        (WidgetTester tester) async {
      await tester.pumpWidget(createTestWidget(gameManager: mockGameManager));

      await tester.tap(find.byIcon(Icons.restart_alt));
      await tester.pump();

      verify(mockGameManager.resetGame()).called(1);
    });
  });

  group('GameScreen Pause/Resume Toggle', () {
    /// GIVEN GameScreen with phase=playing
    /// WHEN checking control buttons
    /// THEN pause button is present (play_arrow is NOT present)
    ///
    /// Tests conditional rendering: pause button shown only when phase == GamePhase.playing
    testWidgets(
        'givenGameScreenWithPhasePlaying_whenCheckingControls_thenPauseButtonPresent',
        (WidgetTester tester) async {
      when(mockGameState.phase).thenReturn(GamePhase.playing);

      await tester.pumpWidget(createTestWidget(gameManager: mockGameManager));

      expect(find.byIcon(Icons.pause), findsOneWidget);
      expect(find.byIcon(Icons.play_arrow), findsNothing);
    });

    /// GIVEN GameScreen with phase=ready and activeBalls not empty
    /// WHEN checking control buttons
    /// THEN resume button (play_arrow) is present
    ///
    /// Tests conditional rendering: resume button shown when phase == GamePhase.ready AND activeBalls.isNotEmpty
    testWidgets(
        'givenGameScreenWithPhaseReadyAndActiveBalls_whenCheckingControls_thenResumeButtonPresent',
        (WidgetTester tester) async {
      when(mockGameState.phase).thenReturn(GamePhase.ready);
      when(mockGameState.activeBalls)
          .thenReturn([Ball(position: Vector2(100, 100))]);

      await tester.pumpWidget(createTestWidget(gameManager: mockGameManager));

      expect(find.byIcon(Icons.play_arrow), findsOneWidget);
      expect(find.byIcon(Icons.pause), findsNothing);
    });

    /// GIVEN GameScreen with phase=ready and activeBalls empty
    /// WHEN checking control buttons
    /// THEN neither pause nor resume button is present
    testWidgets(
        'givenGameScreenWithPhaseReadyAndNoActiveBalls_whenCheckingControls_thenNoPauseOrResumeButton',
        (WidgetTester tester) async {
      when(mockGameState.phase).thenReturn(GamePhase.ready);
      when(mockGameState.activeBalls).thenReturn([]);

      await tester.pumpWidget(createTestWidget(gameManager: mockGameManager));

      expect(find.byIcon(Icons.pause), findsNothing);
      expect(find.byIcon(Icons.play_arrow), findsNothing);
    });

    /// GIVEN GameScreen with phase=playing
    /// WHEN user taps pause button
    /// THEN GameManager.pauseGame is called
    testWidgets(
        'givenGameScreenWithPhasePlaying_whenUserTapsPauseButton_thenPauseGameCalled',
        (WidgetTester tester) async {
      when(mockGameState.phase).thenReturn(GamePhase.playing);

      await tester.pumpWidget(createTestWidget(gameManager: mockGameManager));

      await tester.tap(find.byIcon(Icons.pause));
      await tester.pump();

      verify(mockGameManager.pauseGame()).called(1);
    });

    /// GIVEN GameScreen with phase=ready and activeBalls not empty
    /// WHEN user taps resume button
    /// THEN GameManager.resumeGame is called
    testWidgets(
        'givenGameScreenWithPhaseReady_whenUserTapsResumeButton_thenResumeGameCalled',
        (WidgetTester tester) async {
      when(mockGameState.phase).thenReturn(GamePhase.ready);
      when(mockGameState.activeBalls)
          .thenReturn([Ball(position: Vector2(100, 100))]);

      await tester.pumpWidget(createTestWidget(gameManager: mockGameManager));

      await tester.tap(find.byIcon(Icons.play_arrow));
      await tester.pump();

      verify(mockGameManager.resumeGame()).called(1);
    });
  });

  group('GameScreen Next Level Conditional Display', () {
    /// GIVEN GameScreen with phase=gameOver and ballsRemaining=0
    /// WHEN checking control buttons
    /// THEN "Next Level" button is present
    ///
    /// Tests conditional rendering: next level button shown only when phase == GamePhase.gameOver AND ballsRemaining <= 0
    testWidgets(
        'givenGameScreenWithGameOverAndNoBalls_whenCheckingControls_thenTheSummaryOffersNextLevel',
        (WidgetTester tester) async {
      // The round summary carries Next Level now; the controls row no longer
      // grows a button of its own (#30)
      when(mockGameState.phase).thenReturn(GamePhase.gameOver);
      when(mockGameState.ballsRemaining).thenReturn(0);

      await tester.pumpWidget(createTestWidget(gameManager: mockGameManager));

      expect(find.byType(RoundSummaryPanel), findsOneWidget);
      expect(find.text('Next Level'), findsOneWidget);
      expect(find.byIcon(Icons.skip_next), findsNothing);
    });

    /// GIVEN a finished round that did not open the next level
    /// WHEN the summary shows
    /// THEN it does not offer Next Level (#116)
    testWidgets(
        'givenGameOverWithTheNextLevelLocked_whenTheSummaryShows_thenNextLevelIsNotOffered',
        (WidgetTester tester) async {
      when(mockGameState.phase).thenReturn(GamePhase.gameOver);
      when(mockGameState.ballsRemaining).thenReturn(0);
      when(mockGameManager.nextLevelOpen).thenReturn(false);

      await tester.pumpWidget(createTestWidget(gameManager: mockGameManager));

      expect(find.byType(RoundSummaryPanel), findsOneWidget);
      expect(find.text('Next Level'), findsNothing);
    });

    /// GIVEN GameScreen with phase=ready (not gameOver)
    /// WHEN checking control buttons
    /// THEN "Next Level" button is NOT present
    testWidgets(
        'givenGameScreenWithPhaseReady_whenCheckingControls_thenNextLevelButtonNotPresent',
        (WidgetTester tester) async {
      when(mockGameState.phase).thenReturn(GamePhase.ready);
      when(mockGameState.ballsRemaining).thenReturn(0);

      await tester.pumpWidget(createTestWidget(gameManager: mockGameManager));

      expect(find.text('Next Level'), findsNothing);
    });

    /// GIVEN GameScreen with phase=gameOver but ballsRemaining > 0
    /// WHEN checking control buttons
    /// THEN "Next Level" button is NOT present
    testWidgets(
        'givenGameScreenWithGameOverButBallsRemaining_whenCheckingControls_thenNextLevelButtonNotPresent',
        (WidgetTester tester) async {
      when(mockGameState.phase).thenReturn(GamePhase.gameOver);
      when(mockGameState.ballsRemaining).thenReturn(5);

      await tester.pumpWidget(createTestWidget(gameManager: mockGameManager));

      expect(find.text('Next Level'), findsNothing);
    });

    /// GIVEN GameScreen with phase=gameOver and ballsRemaining=0
    /// WHEN user taps "Next Level" button
    /// THEN GameManager.nextLevel is called
    testWidgets(
        'givenGameScreenWithGameOver_whenUserTapsNextLevelButton_thenNextLevelCalled',
        (WidgetTester tester) async {
      when(mockGameState.phase).thenReturn(GamePhase.gameOver);
      when(mockGameState.ballsRemaining).thenReturn(0);

      await tester.pumpWidget(createTestWidget(gameManager: mockGameManager));

      // The summary scrolls when the test's screen is shorter than it
      await tester.ensureVisible(find.text('Next Level'));
      await tester.tap(find.text('Next Level'));
      await tester.pump();

      verify(mockGameManager.nextLevel()).called(1);
    });
  });

  group('GameScreen Back Navigation', () {
    /// GIVEN GameScreen is rendered
    /// WHEN user taps back button
    /// THEN Navigator.pop is called (verified by MenuScreen appearing)
    ///
    /// Back button triggers Navigator.of(context).pop(). We verify this by checking
    /// that tapping the button causes navigation away from GameScreen.
    testWidgets(
        'givenGameScreenRendered_whenUserTapsBackButton_thenNavigationOccurs',
        (WidgetTester tester) async {
      await tester.pumpWidget(createTestWidget(gameManager: mockGameManager));

      // Verify GameScreen is displayed
      expect(find.byType(GameScreen), findsOneWidget);

      // Tap back button
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      // After pop, GameScreen should no longer be in tree
      expect(find.byType(GameScreen), findsNothing);
    });

    testWidgets(
        'given GameScreen shown, when it is removed from the tree, then the game loop is stopped',
        (WidgetTester tester) async {
      // Given
      await tester.pumpWidget(createTestWidget(gameManager: mockGameManager));
      await tester.pump();

      // When
      await tester.pumpWidget(const SizedBox());

      // Then: the screen lets go of the clock it gave the loop, which stops it
      final host =
          verify(mockGameManager.attachVsync(captureAny)).captured.single;
      verify(mockGameManager.detachVsync(host)).called(1);
    });
  });

  group('GameScreen App Lifecycle', () {
    /// Sends the app to the background the way Android does when the player
    /// presses Home, and brings it back.
    Future<void> sendToBackground(WidgetTester tester) async {
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump();
    }

    Future<void> bringBack(WidgetTester tester) async {
      for (final state in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump();
    }

    testWidgets(
        'given a ball in play, when the app goes to the background, then the game is paused once',
        (WidgetTester tester) async {
      // Given
      when(mockGameState.phase).thenReturn(GamePhase.playing);
      await tester.pumpWidget(createTestWidget(gameManager: mockGameManager));
      addTearDown(() => bringBack(tester));

      // When
      await sendToBackground(tester);

      // Then
      verify(mockGameManager.pauseGame()).called(1);
    });

    testWidgets(
        'given a game paused by going to the background, when the app returns, then it does not resume by itself',
        (WidgetTester tester) async {
      // Given
      when(mockGameState.phase).thenReturn(GamePhase.playing);
      await tester.pumpWidget(createTestWidget(gameManager: mockGameManager));
      await sendToBackground(tester);

      // When
      await bringBack(tester);

      // Then: resuming is the player's choice
      verifyNever(mockGameManager.resumeGame());
    });

    testWidgets(
        'given no ball in play, when the app goes to the background, then nothing is paused',
        (WidgetTester tester) async {
      // Given: phase is ready (the default stub)
      await tester.pumpWidget(createTestWidget(gameManager: mockGameManager));
      addTearDown(() => bringBack(tester));

      // When
      await sendToBackground(tester);

      // Then
      verifyNever(mockGameManager.pauseGame());
    });

    testWidgets(
        'given the game screen has been left, when the app goes to the background, then nothing is paused',
        (WidgetTester tester) async {
      // Given
      when(mockGameState.phase).thenReturn(GamePhase.playing);
      await tester.pumpWidget(createTestWidget(gameManager: mockGameManager));
      await tester.pumpWidget(const SizedBox());
      addTearDown(() => bringBack(tester));

      // When
      await sendToBackground(tester);

      // Then: the screen's listener went with it
      verifyNever(mockGameManager.pauseGame());
    });
  });

  group('GameScreen Consumer State Display', () {
    /// GIVEN GameScreen is rendered with different state values
    /// WHEN Consumer rebuilds with new mock state
    /// THEN UI displays current mock state values
    ///
    /// Note: Testing actual Consumer rebuild on notifyListeners() requires a real
    /// ChangeNotifier, not a mock. These tests verify Consumer accesses current state.
    /// The UI updating on state changes is tested implicitly through conditional rendering
    /// tests (pause/resume toggle, next level conditional display).
    testWidgets(
        'givenGameScreenRendered_whenConsumerAccesses State_thenCurrentStateDisplayed',
        (WidgetTester tester) async {
      // Render with different state values
      when(mockGameState.levelScore).thenReturn(5000);
      when(mockGameState.ballsRemaining).thenReturn(5);
      when(mockGameState.currentLevelNumber).thenReturn(10);
      when(mockGameState.daily).thenReturn(null);

      await tester.pumpWidget(createTestWidget(gameManager: mockGameManager));

      // Verify Consumer displays current state values
      expect(find.text('5000'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      expect(find.text('10'), findsOneWidget);
    });
  });

  group('For a screen reader', () {
    /// The board is one canvas, so the header and the announcements are what
    /// a player who cannot see it has.
    testWidgets(
        'the score, balls left and level are labelled values, the score as a number in full',
        (tester) async {
      final semantics = tester.ensureSemantics();
      when(mockGameState.levelScore).thenReturn(12500);

      await tester.pumpWidget(createTestWidget(gameManager: mockGameManager));

      expect(tester.getSemantics(find.bySemanticsLabel(GameStrings.score)),
          matchesSemantics(label: GameStrings.score, value: '12,500'));
      expect(tester.getSemantics(find.bySemanticsLabel(GameStrings.ballsLeft)),
          matchesSemantics(label: GameStrings.ballsLeft, value: '15'));
      expect(tester.getSemantics(find.bySemanticsLabel(GameStrings.level)),
          matchesSemantics(label: GameStrings.level, value: '3'));
      semantics.dispose();
    });

    testWidgets(
        'a ball landing is announced with its points and slot, each time, until the screen closes',
        (tester) async {
      final landings = ValueNotifier<BallLanding?>(null);
      when(mockGameManager.lastLanding).thenReturn(landings);
      await tester.pumpWidget(createTestWidget(gameManager: mockGameManager));

      landings.value = BallLanding(points: 1000, slotIndex: 3, slotCount: 7);
      landings.value = BallLanding(points: 1000, slotIndex: 3, slotCount: 7);
      landings.value = BallLanding(points: 2000, slotIndex: 0, slotCount: 7);

      expect(
          tester
              .takeAnnouncements()
              .map((announcement) => announcement.message),
          [
            '1,000 points, centre slot',
            '1,000 points, centre slot',
            '2,000 points, left edge slot',
          ]);

      await tester.pumpWidget(const SizedBox());
      landings.value = BallLanding(points: 50, slotIndex: 1, slotCount: 7);
      expect(tester.takeAnnouncements(), isEmpty);
    });

    testWidgets('each control button says what it does', (tester) async {
      when(mockGameState.phase).thenReturn(GamePhase.playing);

      await tester.pumpWidget(createTestWidget(gameManager: mockGameManager));

      for (final name in [
        GameStrings.back,
        GameStrings.pause,
        GameStrings.restart,
        GameStrings.howToPlay,
      ]) {
        expect(find.byTooltip(name), findsOneWidget, reason: name);
      }
    });
  });
}
