import 'dart:ui';

/// The look of a band of levels: its felt, lit and in shade, and the colour
/// its rail glows in and its level sign is written in.
class LevelBand {
  final String name;
  final Color felt;
  final Color feltShade;
  final Color rim;

  const LevelBand({
    required this.name,
    required this.felt,
    required this.feltShade,
    required this.rim,
  });
}

class GameConstants {
  // Physics constants
  static const double gravity = 980.0; // pixels/second^2
  /// The share of a ball's speed kept over each 1/60 s: the physics applies
  /// it per second of play, so it does not change with the step.
  static const double airResistance = 0.999;
  static const double bounceDamping = 0.7;

  /// The share of a ball's speed into a pin that a pin gives back.
  static const double pinRestitution = 0.8;

  /// A pin met by a ball whose centre is above this height is in the entry
  /// rows. A pin there catches a ball moving at [entryCatchMinSpeed] or
  /// more, as one coming in off the dome does: it gives back
  /// [entryPinRestitution] of its speed into the pin and keeps
  /// [entryPinGrip] of its speed along it, so the ball falls on from about
  /// where the launch put it and launch power is aim (#112). A slower ball
  /// bounces as off any pin, so none comes to balance on one
  static const double entryRowsBottomY = 230.0;
  static const double entryPinRestitution = 0.1;
  static const double entryPinGrip = 0.2;
  static const double entryCatchMinSpeed = 250.0;
  static const double minVelocity = 10.0;

  // Ball constants
  static const double ballRadius = 8.0;
  static const double ballMass = 1.0;

  // Peg constants
  /// Every regular pin's radius: one size, so the layouts read as designed.
  static const double pinRadius = 10.0;
  static const double specialPegRadius = 15.0;

  /// Smallest gap, edge to edge, between two pegs or between a peg and a
  /// field wall. A gap narrower than a ball is a pocket the ball rests in.
  static const double minPegGap = ballRadius * 2 + 2.0;

  // Board constants
  static const double boardWidth = 400.0;
  static const double boardHeight = 600.0;
  static const double launchAreaHeight = 80.0;
  static const double slotAreaHeight = 80.0;

  // Launch channel constants
  static const double launchChannelWidth = 30.0;
  static const double launchChannelStartX =
      boardWidth - launchChannelWidth - 10.0;
  static const double launchChannelStartY = boardHeight - slotAreaHeight - 50.0;
  static const double launchChannelEndY = 110.0;

  /// Where the channel's inner wall stops. It must not rise to
  /// [launchChannelEndY]: the mouth under the dome then looks too narrow for
  /// a ball (the owner's decision on the visual overhaul, #22).
  static const double launchChannelInnerWallTopY = 135.0;
  static const double ballLaunchX =
      launchChannelStartX + launchChannelWidth / 2;
  static const double ballLaunchY = launchChannelStartY;

  /// How fast a ball leaves the top of the launch channel, moving straight
  /// up, at no power and at full power. From there the physics has it: it
  /// meets the dome and rides it for as long as its speed presses it there.
  /// The least must carry a ball out of the channel's mouth into the field
  /// (#96); the most carries it under the top of the dome to come down by
  /// the far wall, short of riding the dome down to its far foot, where the
  /// wall would turn it back and break the order of entry points (#112)
  static const double launchSpeedMin = 370.0;
  static const double launchSpeedMax = 775.0;

  // Field boundary constants (playfield area where balls interact with pegs/slots)
  // Left boundary slightly inside the board to align near leftmost slot
  static const double fieldLeftBoundaryX = 25.0;

  /// How wide each of the two edge (2,000) slots is. The row of slots lies
  /// between the field walls; the edge slots are just wider than the ball,
  /// so that they stay the hardest to hit and are drawn exactly as they can
  /// be reached. Set from the scoring simulation by the owner (#92): at 22
  /// about one ball in nine lands in a 2,000 slot
  static const double edgeSlotWidth = 22.0;
  // Right boundary at left edge of launch channel (blocks entry from playfield)
  static const double fieldRightBoundaryX = launchChannelStartX; // 360.0

  /// The curved top boundary of the board: a quadratic bezier from the start
  /// point through the control point to the end point. The physics bounces
  /// balls off it, the painter draws it, and the peg generators keep clear of it.
  static const double topCurveStartX = 30.0;
  static const double topCurveStartY = 110.0;
  static const double topCurveControlX = 210.0;
  static const double topCurveControlY =
      -100.0; // Above the board, so the curve bows upward
  static const double topCurveEndX = 390.0;
  static const double topCurveEndY = 110.0;

  /// The dome's height at [x], between [topCurveStartX] and [topCurveEndX].
  /// The control point is midway between the ends, so x moves evenly along
  /// the curve and its parameter is the share of the way across.
  static double topCurveYAt(double x) {
    final t = (x - topCurveStartX) / (topCurveEndX - topCurveStartX);
    return (1 - t) * (1 - t) * topCurveStartY +
        2 * (1 - t) * t * topCurveControlY +
        t * t * topCurveEndY;
  }

  /// Where a launched ball enters the pin field: the height at which it
  /// comes down past the dome's feet (#112).
  static const double fieldEntryY = topCurveStartY;

  // Game constants
  static const int ballsPerRound = 20;

  /// The prize pegs on every level. With all of them to collect, the bonus
  /// comes in 35 to 50% of rounds on every band of levels, measured with
  /// `tool/scoring_simulation_test.dart` (#113).
  static const int prizePegsPerLevel = 5;

  /// The seconds of play in which all the prize pegs must be won, from the
  /// first collected, before the collected ones light again
  /// (`GameState.updatePrizeWindow`): [prizeWindowSeconds] on level 1 down to
  /// [prizeWindowSecondsHardest] from [hardestLayoutLevel] on. With the prize
  /// pegs inside the pins, where most balls pass, this is what keeps the
  /// bonus rare: by the owner's decision it comes in about three rounds of
  /// four on level 1 and one in four from level 20.
  static const double prizeWindowSeconds = 12.0;
  static const double prizeWindowSecondsHardest = 4.25;

  /// The prize window on level [levelNumber].
  static double prizeWindowSecondsFor(int levelNumber) => alongDifficulty(
      levelNumber, prizeWindowSeconds, prizeWindowSecondsHardest);

  /// The line every peg layout is mirrored across: the middle of the board,
  /// where the prize pegs, the tulips and the triangle's apex stand.
  static const double centreLineX = boardWidth / 2;

  /// Where prize pegs are placed: a five like a die's on the centre line, a
  /// pair [prizeColumnSway] either side of [prizeColumnX], one on the line a
  /// step of [prizeColumnStep] lower, and another pair a step below that. Its
  /// middle is halfway down the height the level's pins cover
  /// (`Level.prizeMiddleFor`), so it is always inside their outline, by the
  /// owner's rule. The step and the sway change with the level (#115): from
  /// [hardestLayoutLevel] on they are [prizeColumnStepHardest] and
  /// [prizeColumnSwayHardest] (`Level.prizeColumnStepFor` and
  /// `Level.prizeColumnSwayFor`). The five grows wider and taller on later
  /// levels, where denser pins bounce a ball through more of it: a compact
  /// five is easy for one ball to sweep. The sway cannot go below 24, or a
  /// pair would leave a ball too little room between them. With
  /// [prizeWindowBalls] they set the bonus rate; measure with
  /// `tool/scoring_simulation_test.dart` before changing any of these (#113).
  static const double prizeColumnX = centreLineX;
  static const double prizeColumnStep = 38.0;
  static const double prizeColumnSway = 31.0;
  static const double prizeColumnSwayHardest = 38.0;
  static const double prizeColumnStepHardest = 55.0;

  /// The level from which the layouts and the prize column are at their
  /// hardest (#115). It is the level at which the bonus stops growing
  /// ([bonusBallsMax]), so the layouts get harder for as long as the bonus
  /// gets richer.
  static const int hardestLayoutLevel = 20;

  /// The daily board (#117) plays with the layout, features, colours and
  /// bonus of one of these levels, picked by the date: never the first two,
  /// which have no features, and the hardest layouts at most.
  static const int dailyFirstLevel = 3;
  static const int dailyLastLevel = hardestLayoutLevel;

  /// The Google Play Games leaderboard that daily scores are posted to. The
  /// leaderboard is off while this is empty, which it is until the game and
  /// its leaderboard are set up in Play Console (see the owner's steps on
  /// #117): no score leaves the phone and nothing signs in to Play Games.
  static const String dailyLeaderboardId = '';

  /// How far [levelNumber] is along the difficulty curve: 0 on level 1,
  /// rising evenly to 1 at [hardestLayoutLevel], and 1 on every level after.
  static double difficultyFor(int levelNumber) =>
      ((levelNumber - 1) / (hardestLayoutLevel - 1)).clamp(0.0, 1.0);

  /// The value [levelNumber] takes between [easiest], on level 1, and
  /// [hardest], from [hardestLayoutLevel] on.
  static double alongDifficulty(
          int levelNumber, double easiest, double hardest) =>
      easiest + (hardest - easiest) * difficultyFor(levelNumber);

  /// The hexagonal layout: pins [hexagonalSpacing] apart along a row and rows
  /// [hexagonalRowStep] apart on level 1; the `Hardest` values from
  /// [hardestLayoutLevel] on (#115). Closer rows fit one more row in the
  /// same height, and closer pins scatter a ball more.
  static const double hexagonalSpacing = 45.0;
  static const double hexagonalSpacingHardest = 42.0;
  static const double hexagonalRowStep = 38.0;
  static const double hexagonalRowStepHardest = 36.0;

  /// The triangle layout, in the same way: pins [triangleSpacing] apart,
  /// rows [triangleRowStep] apart on level 1.
  static const double triangleSpacing = 50.0;
  static const double triangleSpacingHardest = 46.0;
  static const double triangleRowStep = 40.0;
  static const double triangleRowStepHardest = 37.0;

  /// How far above the bottom of the board the random layout's pins stop:
  /// 230 px on level 1 (pins down to y = 370 on the 600 px board) and 265 px
  /// (y = 335) from [hardestLayoutLevel] on, so
  /// that on later levels more of the prize column stands in open field and
  /// fewer pins turn balls onto it (#115). Down to y = 400, as before, they
  /// stood among the prize pegs and the bonus came in two rounds of three on
  /// random levels. The field above fills by level 2, so the number of pins
  /// no longer grows with the level.
  static const double randomLayoutBottomMargin = 230.0;
  static const double randomLayoutBottomMarginHardest = 265.0;

  /// How much a slot pays during the fever that follows the bonus.
  static const int feverMultiplier = 2;

  /// How long the fever lasts, in seconds of play: it runs down only while a
  /// ball is in play, so neither pausing nor waiting to launch uses it up.
  static const double feverSeconds = 8.0;
  static const int bonusBallsBase = 5;

  /// The most balls a bonus drops. The bonus grows with the level and
  /// reaches this at level 20; without it a high level dropped more balls
  /// than the player launches (owner's decision, #72)
  static const int bonusBallsMax = 15;

  /// The balls dropped when every prize peg on [levelNumber] is collected.
  static int bonusBallsFor(int levelNumber) {
    final grown = bonusBallsBase + levelNumber ~/ 2;
    return grown < bonusBallsMax ? grown : bonusBallsMax;
  }

  // Board features (#114): which levels have which is Level.featureKindsFor.
  // Where they stand and how they behave were set with
  // `tool/scoring_simulation_test.dart`, so that the bonus still comes in 35
  // to 50% of rounds on every band of levels.

  /// A tulip's body, and where the two stand: in the pins, one each side of
  /// the prize column. Lower down they stood in the two streams of balls
  /// down the sides and knocked them inwards onto the prize pegs, and the
  /// bonus came in four rounds out of five. Each tulip's trigger pin is
  /// [tulipTriggerOffsetX] outwards and [tulipTriggerRise] up from it, so a
  /// ball can still fall into its mouth from straight above.
  static const double tulipRadius = 12.0;
  static const double tulipLeftX = 110.0;
  static const double tulipRightX = 290.0;
  static const double tulipY = 250.0;
  static const double tulipTriggerOffsetX = 22.0;
  static const double tulipTriggerRise = 42.0;
  static const double tulipTriggerRadius = 9.5;

  /// How long a tulip stays open after its trigger pin is hit, in seconds of
  /// play, unless it catches a ball first. The trigger pin is in the entry
  /// rows (#112), which drop a caught ball from it onto the tulip: open for
  /// 0.6 s, tulips caught three times as many balls (5.3 a round) and the
  /// paid balls lifted the bonus over 50% of rounds.
  static const double tulipOpenSeconds = 0.2;

  /// How far from straight up, in radians, a ball can meet an open tulip and
  /// still fall into its mouth.
  static const double tulipMouthHalfAngle = 0.4;

  /// The balls a tulip pays for each ball it catches: about five a round on
  /// a level with tulips. Paid balls are more chances at the prize pegs, so
  /// this moves the bonus rate.
  static const int tulipPayoutBalls = 2;

  /// A windmill: four blades of [windmillBladeLength] from a hub at
  /// ([windmillX], [windmillY]), turning at [windmillSpin] radians a second
  /// of play. It turns anticlockwise, so its top throws balls out towards
  /// the wall and not in towards the prize pegs.
  static const double windmillX = 100.0;
  static const double windmillY = 320.0;
  static const double windmillBladeLength = 24.0;
  static const int windmillBlades = 4;
  static const double windmillSpin = -3.0;

  /// Half the thickness of a windmill blade and of the centre gate's bar.
  static const double featureBarHalfThickness = 2.5;

  /// The centre gate: a bar of half length [centreGateHalfLength] that
  /// rocks about a pivot at the mouth of the centre slot, [centreGateY]
  /// down, up to [centreGateSwing] radians either way of level and back
  /// every [centreGatePeriod] seconds of play. Level, it turns balls away
  /// from the slot; steep, it guides them down its length into it.
  static const double centreGateY = 530.0;
  static const double centreGateHalfLength = 18.0;
  static const double centreGateSwing = 1.05;
  static const double centreGatePeriod = 3.2;

  // Bonus balls drop from the top of the playfield, above the first peg row
  static const double bonusBallSpawnY = 70.0;
  static const double bonusBallSpawnMinX = 120.0;
  static const double bonusBallSpawnMaxX = 300.0;

  // Palette: every colour in the game comes from this set
  static const Color goldColor = Color(0xFFFFD34D);
  static const Color magentaColor = Color(0xFFFF3D9A);
  static const Color violetColor = Color(0xFFA77BFF);
  static const Color blueColor = Color(0xFF3FA9FF);
  static const Color slateColor = Color(0xFF7C89B8);
  static const Color cyanColor = Color(0xFF2DE2E6);
  static const Color brassColor = Color(0xFFD9A441);
  static const Color chromeColor = Color(0xFFE9EEF8);
  static const Color cabinetColor = Color(0xFF0A0C16);
  static const Color feltColor = Color(0xFF1D2760);
  static const Color feltShadeColor = Color(0xFF0B0F24);
  static const Color inkColor = Color(0xFFF2F5FB);
  static const Color mutedColor = Color(0xFF8E98B3);

  // Roles: what each colour means on screen. Gold is score and bonus only,
  // brass never glows (a glowing peg is always a prize), and slot tiers run
  // cool to hot.
  static const Color backgroundColor = cabinetColor;
  static const Color boardColor = feltColor;
  static const Color ballColor = chromeColor;
  static const Color normalPegColor = brassColor;
  static const Color specialPegColor = goldColor;
  static const Color bonusBallColor = goldColor;
  static const Color slot2000Color = magentaColor;
  static const Color slot1000Color = violetColor;
  static const Color slot200Color = blueColor;
  static const Color slot50Color = slateColor;

  /// How many levels share a look before it changes.
  static const int levelsPerBand = 5;

  /// The bands of levels, in order. Each felt is dark enough for every role
  /// colour to stand out on it, and no rim is gold or brass: gold is score
  /// and prizes, brass is pins. A test checks both.
  static const List<LevelBand> levelBands = [
    LevelBand(
        name: 'Midnight',
        felt: feltColor,
        feltShade: feltShadeColor,
        rim: primaryColor),
    LevelBand(
      name: 'Lagoon',
      felt: Color(0xFF0E3B3F),
      feltShade: Color(0xFF061A1D),
      rim: Color(0xFF6BF2B5),
    ),
    LevelBand(
      name: 'Plum',
      felt: Color(0xFF36194F),
      feltShade: Color(0xFF160A22),
      rim: Color(0xFFD7DCFF),
    ),
    LevelBand(
      name: 'Ember',
      felt: Color(0xFF4A1626),
      feltShade: Color(0xFF1F090F),
      rim: Color(0xFFFF7A66),
    ),
  ];

  /// The band [levelNumber] belongs to. Beyond the last band they come round
  /// again, so the look keeps changing however far the player goes.
  static LevelBand bandForLevel(int levelNumber) {
    final index = levelNumber < 1 ? 0 : (levelNumber - 1) ~/ levelsPerBand;
    return levelBands[index % levelBands.length];
  }

  // UI Colors
  static const Color primaryColor = cyanColor;
  static const Color onPrimaryColor = Color(0xFF06262A);
  static const Color secondaryColor = goldColor;
  static const Color surfaceColor = Color(0xFF171C36);
  static const Color errorColor = Color(0xFFCF6679);

  // Debug options
  static const bool showPegSpacing = false;

  /// How many fixed physics steps make a second of play, whatever the
  /// display's frame rate. Small enough steps that the fastest ball moves
  /// less than a pin and a ball across in one.
  static const int physicsStepsPerSecond = 120;

  /// The length of one physics step, in seconds.
  static const double physicsTimeStep = 1.0 / physicsStepsPerSecond;

  /// The most physics steps one frame runs. A frame later than this (the app
  /// was hidden, or the device stalled) loses the rest of its time instead of
  /// catching up on it.
  static const int maxPhysicsIterations = 5;

  // Scoring
  static const Map<int, int> slotPointValues = {
    0: 2000, // Edge slots (hardest to reach)
    1: 200, // Second slots
    2: 50, // Third slots (easiest to reach)
    3: 1000, // Center slot (medium difficulty)
    4: 50, // Third slots (easiest to reach)
    5: 200, // Second slots
    6: 2000, // Edge slots (hardest to reach)
  };

  // Level progression
  static const int additionalPegsPerLevel = 5;

  // Audio
  static const double sfxVolume = 0.8;
}

class GameStrings {
  static const String appName = 'Pachinko Game';
  static const String launchHintReady = 'Drag the plunger to launch';
  static const String launchHintCharging = 'Release to launch';
  static const String howToPlay = 'How to Play';

  /// The callout shown at the first prize peg hit, for a level with
  /// [prizePegs] of them.
  static String prizePegHint(int prizePegs) => 'Hit all $prizePegs in time';

  static const String settings = 'Settings';
  static const String singleBallLaunch = 'One ball at a time';
  static const String singleBallLaunchHint =
      'Wait for the ball in play to land before launching the next. Turn off to launch as many as you like.';
  static const String soundEffects = 'Sound effects';
  static const String volume = 'Volume';
  static const String musicVolume = 'Music volume';
  static const String credits = 'Credits';

  /// Who made the music and the sounds, as the settings screen credits them.
  static const String creditLines = 'Music by Frank Bria\n'
      'Prize peg chime by mokasza, Freesound.org (CC BY 4.0)';

  /// The pages Google Play requires the game to link to, on the publisher's
  /// site. The addresses are also in the Play listing, so change both.
  static const String privacyPolicy = 'Privacy policy';
  static const String privacyPolicyAddress =
      'https://noatakgames.com/privacy-policy';
  static const String terms = 'Terms and conditions';
  static const String termsAddress =
      'https://noatakgames.com/terms-and-conditions';

  /// What the settings screen says when no app on the phone opens links.
  static String linkNotOpened(String address) =>
      'No browser to open it with. The address is $address';
  static const String vibration = 'Vibration';
  static const String vibrationHint =
      'A tick for a pin, stronger for a prize peg, a high slot and the bonus';
  static const String reducedMotion = 'Reduced motion';
  static const String reducedMotionHint =
      'No confetti or shimmer, and a short trail behind the ball. Follows the system until changed.';

  static const String leftHanded = 'Left-handed launcher';
  static const String leftHandedHint =
      'The launcher on the left, so your hand does not cover the board';

  /// What a screen reader hears when a ball lands: "1,000 points, centre
  /// slot". [points] is already written with its thousands grouped.
  static String ballLanded(String points, String slotName) =>
      '$points points, $slotName slot';
  static const String back = 'Back';
  static const String play = 'Play';
  static const String pause = 'Pause';
  static const String resume = 'Resume';
  static const String restart = 'Restart';
  static const String nextLevel = 'Next Level';
  static const String replay = 'Replay';
  static const String menu = 'Menu';
  static const String newBest = 'New best for this level';
  static const String newDailyBest = 'New best for today';

  /// The daily board's name, on its sign and in the header's level tile.
  static const String daily = 'Daily';
  static const String dailyBoard = 'Daily Board';

  /// What the menu says under the Daily Board button: today's best, or that
  /// today's board is still to play, and the streak of days. [best] is
  /// already written with its thousands grouped.
  static String dailyStatus(String? best, int streak) {
    final today = best == null ? 'Not played today' : "Today's best $best";
    return switch (streak) {
      0 => today,
      1 => '$today · Streak 1 day',
      _ => '$today · Streak $streak days',
    };
  }

  /// The stars a round won and how far it was from the next: "2 stars, 1,800
  /// short of 3", or "3 stars". [pointsShort] is already written with its
  /// thousands grouped, and null when there is no next star.
  static String starsWon(int stars, String? pointsShort) {
    final won = switch (stars) {
      0 => 'No stars',
      1 => '1 star',
      _ => '$stars stars',
    };
    return pointsShort == null
        ? won
        : '$won, $pointsShort short of ${stars + 1}';
  }

  static const String levelLocked = 'Locked';
  static const String levelLockedHint = 'Win a star on the level before';
  static const String prizePegs = 'Prize pegs';
  static const String bonusBalls = 'Bonus balls';
  static const String feverPoints = 'Fever ×${GameConstants.feverMultiplier}';
  static const String levelComplete = 'Level Complete!';
  static const String gameOver = 'Game Over';
  static const String score = 'Score';
  static const String level = 'Level';
  static const String ballsRemaining = 'Balls';
  static const String ballsLeft = 'Balls left';
  static const String specialBonus = 'Special Bonus!';
  static const String ballsAdded = 'Bonus Balls Added!';
}
