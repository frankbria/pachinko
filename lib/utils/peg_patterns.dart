import 'dart:math';
import 'package:vector_math/vector_math_64.dart';
import '../models/peg.dart';
import 'constants.dart';

class PegPatterns {
  /// Whether a ball can pass between a peg of [radius] at [position] and every
  /// peg in [pegs], and between it and the field walls and the curved top
  /// boundary.
  ///
  /// Every generator places pegs through this check. A gap narrower than a
  /// ball is a pocket: the ball comes to rest in it and the session soft-locks.
  static bool leavesRoomForBall(
      Iterable<Peg> pegs, Vector2 position, double radius) {
    const gap = GameConstants.minPegGap;
    if (position.x - radius - GameConstants.fieldLeftBoundaryX < gap) {
      return false;
    }
    if (GameConstants.fieldRightBoundaryX - position.x - radius < gap) {
      return false;
    }
    if (_distanceToTopCurve(position) - radius < gap) return false;
    return pegs.every((peg) => gapTo(peg, position, radius) >= gap);
  }

  /// Points along the curved top boundary, about 5 px apart. The straight
  /// lines between them stay within a fiftieth of a pixel of the curve.
  static final List<Vector2> _topCurve = [
    for (int i = 0; i <= 90; i++) _topCurvePoint(i / 90),
  ];

  static Vector2 _topCurvePoint(double t) => Vector2(
        (1 - t) * (1 - t) * GameConstants.topCurveStartX +
            2 * (1 - t) * t * GameConstants.topCurveControlX +
            t * t * GameConstants.topCurveEndX,
        (1 - t) * (1 - t) * GameConstants.topCurveStartY +
            2 * (1 - t) * t * GameConstants.topCurveControlY +
            t * t * GameConstants.topCurveEndY,
      );

  /// The distance from [position] to the curved top boundary: the nearest
  /// point on any of the straight pieces the curve is cut into.
  static double _distanceToTopCurve(Vector2 position) {
    double nearest = double.infinity;
    for (int i = 0; i < _topCurve.length - 1; i++) {
      final start = _topCurve[i];
      final piece = _topCurve[i + 1] - start;
      final along =
          ((position - start).dot(piece) / piece.length2).clamp(0.0, 1.0);
      nearest = min(nearest, (position - (start + piece * along)).length);
    }
    return nearest;
  }

  /// The gap, edge to edge, between [peg] and a peg of [radius] at [position].
  static double gapTo(Peg peg, Vector2 position, double radius) =>
      (position - peg.position).length - radius - peg.radius;

  /// Whether a pin at ([x], [y]) would stand in or beside the launch channel.
  static bool _inLaunchChannel(double x, double y) =>
      x > GameConstants.launchChannelStartX - 30 &&
      y > GameConstants.launchChannelEndY &&
      y < GameConstants.launchChannelStartY + 30;

  /// Adds a pin at ([x], [y]) and its mirror image across
  /// [GameConstants.centreLineX], or neither, if either would leave a ball too
  /// little room or stand in the launch channel; a pin on the line is added
  /// once. Every layout is built this way, so every board is symmetric.
  static bool _addMirrored(List<Peg> pegs, double x, double y) {
    const radius = GameConstants.pinRadius;
    final mirrorX = 2 * GameConstants.centreLineX - x;
    if (_inLaunchChannel(x, y) || _inLaunchChannel(mirrorX, y)) return false;
    final pin = Peg(position: Vector2(x, y), radius: radius);
    if (!leavesRoomForBall(pegs, pin.position, radius)) return false;
    if ((mirrorX - x).abs() < 1e-6) {
      pegs.add(pin);
      return true;
    }
    final mirror = Vector2(mirrorX, y);
    if (!leavesRoomForBall([...pegs, pin], mirror, radius)) return false;
    pegs
      ..add(pin)
      ..add(Peg(position: mirror, radius: radius));
    return true;
  }

  /// Pins scattered at random over the left half, each mirrored on the right.
  static List<Peg> generateRandomPattern(
      Random random, int levelNumber, double boardWidth, double boardHeight) {
    final pegs = <Peg>[];
    final pairCount = (30 + (levelNumber * 3)) ~/ 2;
    final lowestY = boardHeight -
        GameConstants.alongDifficulty(
            levelNumber,
            GameConstants.randomLayoutBottomMargin,
            GameConstants.randomLayoutBottomMarginHardest);

    for (int i = 0; i < pairCount; i++) {
      for (int attempts = 0; attempts < 50; attempts++) {
        final x = 60 + random.nextDouble() * (GameConstants.centreLineX - 60);
        final y = 120 + random.nextDouble() * (lowestY - 120);
        if (_addMirrored(pegs, x, y)) break;
      }
    }

    return pegs;
  }

  /// Rows of pins, each row shifted half a space from the one above, with a
  /// pin on the centre line in every other row.
  static List<Peg> generateHexagonalPattern(
      Random random, int levelNumber, double boardWidth, double boardHeight) {
    final pegs = <Peg>[];
    final hexSpacing = GameConstants.alongDifficulty(levelNumber,
        GameConstants.hexagonalSpacing, GameConstants.hexagonalSpacingHardest);
    final rowOffset = GameConstants.alongDifficulty(levelNumber,
        GameConstants.hexagonalRowStep, GameConstants.hexagonalRowStepHardest);

    const startY = 140.0;
    final endY = boardHeight - 200;
    final rows = ((endY - startY) / rowOffset).floor();

    for (int row = 0; row < rows; row++) {
      final y = startY + (row * rowOffset);
      final xOffset = row.isOdd ? hexSpacing / 2 : 0.0;
      for (double x = GameConstants.centreLineX - xOffset;
          x >= GameConstants.centreLineX - 120;
          x -= hexSpacing) {
        _addMirrored(pegs, x, y);
      }
    }

    return pegs;
  }

  /// Rows that widen by one pin each, centred on the centre line.
  static List<Peg> generateTrianglePattern(
      Random random, int levelNumber, double boardWidth, double boardHeight) {
    final pegs = <Peg>[];
    final spacing = GameConstants.alongDifficulty(levelNumber,
        GameConstants.triangleSpacing, GameConstants.triangleSpacingHardest);
    final rowStep = GameConstants.alongDifficulty(levelNumber,
        GameConstants.triangleRowStep, GameConstants.triangleRowStepHardest);
    const startY = 150.0;
    final endY = boardHeight - 220;

    int row = 0;
    double currentY = startY;

    while (currentY < endY) {
      final pegsInRow = row + 3; // Start with 3 pegs, increase each row
      final startX = GameConstants.centreLineX - (pegsInRow - 1) * spacing / 2;

      // The left half and the middle; the right half is their mirror
      for (int i = 0; i < (pegsInRow + 1) ~/ 2; i++) {
        final x = startX + (i * spacing);
        if (x > 60) _addMirrored(pegs, x, currentY);
      }

      row++;
      currentY += rowStep;
    }

    return pegs;
  }

  static List<Peg> getPatternForLevel(
      Random random, int levelNumber, double boardWidth, double boardHeight) {
    // Use different patterns for different level ranges
    switch (levelNumber % 3) {
      case 0:
        return generateHexagonalPattern(
            random, levelNumber, boardWidth, boardHeight);
      case 1:
        return generateTrianglePattern(
            random, levelNumber, boardWidth, boardHeight);
      default:
        return generateRandomPattern(
            random, levelNumber, boardWidth, boardHeight);
    }
  }
}
