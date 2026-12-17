import 'dart:math';
import 'package:vector_math/vector_math_64.dart';
import 'board_feature.dart';
import 'peg.dart';
import 'slot.dart';
import '../utils/constants.dart';
import '../utils/peg_patterns.dart';

class Level {
  final int levelNumber;
  final String name;
  final List<Peg> pegs;
  final List<Slot> slots;
  final List<Peg> specialPegs;

  /// The level's tulips, windmill and centre gate, as
  /// [featureKindsFor] gives them.
  final List<BoardFeature> features;
  final double boardWidth;
  final double boardHeight;

  Level({
    required this.levelNumber,
    required this.name,
    required this.pegs,
    required this.slots,
    required this.specialPegs,
    this.features = const [],
    this.boardWidth = 400.0,
    this.boardHeight = 600.0,
  });

  /// Generates level [levelNumber]: its pattern, features, prize column and
  /// difficulty go by the number. The pegs are placed by a random sequence
  /// seeded with [seed], the level number unless given, so a level is the
  /// same every time; the daily board gives the date instead (#117), and
  /// its [name].
  factory Level.generate(int levelNumber, double boardWidth, double boardHeight,
      {int? seed, String? name}) {
    final random = Random(seed ?? levelNumber);
    final pegs = <Peg>[];
    final slots = <Slot>[];
    final specialPegs = <Peg>[];

    // Generate regular pegs using pattern-based approach
    final regularPegs = PegPatterns.getPatternForLevel(
        random, levelNumber, boardWidth, boardHeight);
    pegs.addAll(regularPegs);

    // Generate slots with inverse probability distribution
    // The row lies between the field walls, so that every slot is inside
    // the playfield and what is drawn is what a ball can reach
    const slotCount = 7;
    const rowLeft = GameConstants.fieldLeftBoundaryX;
    const rowRight = GameConstants.fieldRightBoundaryX;
    const edgeWidth = GameConstants.edgeSlotWidth;
    const innerWidth = (rowRight - rowLeft - 2 * edgeWidth) / (slotCount - 2);
    double slotLeft = rowLeft;

    for (int i = 0; i < slotCount; i++) {
      final slotWidth = i == 0 || i == slotCount - 1 ? edgeWidth : innerWidth;
      final x = slotLeft + slotWidth / 2;
      slotLeft += slotWidth;
      final y = boardHeight - 40;

      // Inverse probability distribution for scoring
      int points;
      if (i == 0 || i == slotCount - 1) {
        points = 2000; // High points at edges (low probability)
      } else if (i == slotCount ~/ 2) {
        points = 1000; // Medium-high points at center
      } else if (i == 1 || i == slotCount - 2) {
        points = 200; // Medium points
      } else {
        points = 50; // Low points at 1/3 and 2/3 positions (high probability)
      }

      final slot = Slot(
        position: Vector2(x, y),
        width: slotWidth - 4,
        height: 60,
        pointValue: points,
      );
      slots.add(slot);
    }

    final features = _placeFeatures(featureKindsFor(levelNumber), pegs, slots);
    final step = prizeColumnStepFor(levelNumber);
    final sway = prizeColumnSwayFor(levelNumber);

    // The prize pegs, in a five like a die's (a pair, one on the centre line,
    // a pair), centred in the height the pins cover, so they are always inside
    // the layout's outline. The shape is symmetric, so the pins taken out to
    // leave a ball room around it are too.
    final middle = prizeMiddleFor(regularPegs);
    const centre = GameConstants.prizeColumnX;
    for (final spot in [
      Vector2(centre - sway, middle - step),
      Vector2(centre + sway, middle - step),
      Vector2(centre, middle),
      Vector2(centre - sway, middle + step),
      Vector2(centre + sway, middle + step),
    ]) {
      _makeRoom(pegs, spot, GameConstants.specialPegRadius);
      final specialPeg = Peg(
        position: spot,
        radius: GameConstants.specialPegRadius,
        type: PegType.special,
        isHighlighted: true,
      );
      pegs.add(specialPeg);
      specialPegs.add(specialPeg);
    }

    return Level(
      levelNumber: levelNumber,
      name: name ?? 'Level $levelNumber',
      pegs: pegs,
      slots: slots,
      specialPegs: specialPegs,
      features: features,
      boardWidth: boardWidth,
      boardHeight: boardHeight,
    );
  }

  /// The height of the middle prize peg on a board of [pins]: halfway
  /// between the highest pin and the lowest, so the five are inside the
  /// layout, never below it.
  static double prizeMiddleFor(List<Peg> pins) {
    final ys = pins.map((pin) => pin.position.y);
    return (ys.reduce(min) + ys.reduce(max)) / 2;
  }

  /// How far apart the rows of the prize five stand on level [levelNumber]:
  /// further on later levels (#115).
  static double prizeColumnStepFor(int levelNumber) =>
      GameConstants.alongDifficulty(levelNumber, GameConstants.prizeColumnStep,
          GameConstants.prizeColumnStepHardest);

  /// How far either side of the centre line the prize five's pairs stand on
  /// level [levelNumber]: further on later levels, so that one ball cannot
  /// sweep it (#115).
  static double prizeColumnSwayFor(int levelNumber) =>
      GameConstants.alongDifficulty(levelNumber, GameConstants.prizeColumnSway,
          GameConstants.prizeColumnSwayHardest);

  /// Which features level [levelNumber] has. The first two levels have
  /// none, so the first round teaches the pins and slots alone; tulips come
  /// on odd levels from 3 and on every level after 20, a windmill on even
  /// levels from 4, and the centre gate on every fifth level, the last of
  /// each band.
  static Set<FeatureKind> featureKindsFor(int levelNumber) => {
        if (levelNumber >= 3 && (levelNumber.isOdd || levelNumber > 20))
          FeatureKind.tulips,
        if (levelNumber >= 4 && levelNumber.isEven) FeatureKind.windmill,
        if (levelNumber >= 5 && levelNumber % 5 == 0) FeatureKind.centreGate,
      };

  /// Places the features of [kinds], taking out the regular pegs in their
  /// way, and adds each tulip's trigger pin to [pegs]. The centre gate stands
  /// over the middle slot of [slots].
  static List<BoardFeature> _placeFeatures(
      Set<FeatureKind> kinds, List<Peg> pegs, List<Slot> slots) {
    final features = <BoardFeature>[];
    if (kinds.contains(FeatureKind.tulips)) {
      for (final (x, outwards) in const [
        (GameConstants.tulipLeftX, -1.0),
        (GameConstants.tulipRightX, 1.0),
      ]) {
        final position = Vector2(x, GameConstants.tulipY);
        final trigger = Peg(
          position: position +
              Vector2(outwards * GameConstants.tulipTriggerOffsetX,
                  -GameConstants.tulipTriggerRise),
          radius: GameConstants.tulipTriggerRadius,
        );
        _makeRoom(pegs, position, GameConstants.tulipRadius);
        _makeRoom(pegs, trigger.position, trigger.radius);
        pegs.add(trigger);
        features.add(Tulip(position: position, triggerPin: trigger));
      }
    }
    if (kinds.contains(FeatureKind.windmill)) {
      final windmill = Windmill(
          pivot: Vector2(GameConstants.windmillX, GameConstants.windmillY));
      _makeRoom(pegs, windmill.centre, windmill.reach);
      features.add(windmill);
    }
    if (kinds.contains(FeatureKind.centreGate)) {
      final gate = CentreGate(
          pivot: Vector2(
              slots[slots.length ~/ 2].position.x, GameConstants.centreGateY));
      _makeRoom(pegs, gate.centre, gate.reach);
      features.add(gate);
    }
    return features;
  }

  /// Takes out of [pegs] every peg that would leave less than a ball's room
  /// between it and a circle of [radius] at [centre].
  static void _makeRoom(List<Peg> pegs, Vector2 centre, double radius) =>
      pegs.removeWhere((peg) =>
          PegPatterns.gapTo(peg, centre, radius) < GameConstants.minPegGap);

  /// The level's tulips.
  Iterable<Tulip> get tulips => features.whereType<Tulip>();

  void reset() {
    for (final peg in pegs) {
      peg.reset();
    }
    for (final feature in features) {
      feature.reset();
    }
    for (final slot in slots) {
      slot.reset();
    }
  }

  bool get allSpecialPegsHit {
    return specialPegs.every((peg) => peg.hasBeenHit);
  }

  double get launchX => GameConstants.ballLaunchX;
  double get launchY => GameConstants.ballLaunchY;
}
