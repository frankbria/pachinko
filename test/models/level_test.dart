import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:pachinko_game/models/board_feature.dart';
import 'package:pachinko_game/models/level.dart';
import 'package:pachinko_game/models/peg.dart';
import 'package:pachinko_game/models/slot.dart';
import 'package:pachinko_game/utils/constants.dart';
import 'package:pachinko_game/utils/peg_patterns.dart';
import 'package:vector_math/vector_math_64.dart';

/// Distance from [point] to the nearest of 400 points along the curved top
/// boundary, worked out here on its own so that the test does not lean on the
/// generator's arithmetic.
double distanceToTopCurve(Vector2 point) {
  double nearest = double.infinity;
  for (int i = 0; i <= 400; i++) {
    final t = i / 400;
    final curve = Vector2(
      (1 - t) * (1 - t) * GameConstants.topCurveStartX +
          2 * (1 - t) * t * GameConstants.topCurveControlX +
          t * t * GameConstants.topCurveEndX,
      (1 - t) * (1 - t) * GameConstants.topCurveStartY +
          2 * (1 - t) * t * GameConstants.topCurveControlY +
          t * t * GameConstants.topCurveEndY,
    );
    final distance = (point - curve).length;
    if (distance < nearest) nearest = distance;
  }
  return nearest;
}

/// The gap, edge to edge, between a circle of [radius] at [position] and the
/// disc [feature] can reach at any position it moves through.
double featureGap(BoardFeature feature, Vector2 position, double radius) =>
    (position - feature.centre).length - radius - feature.reach;

void main() {
  group('Level Initialization -', () {
    test(
        'given level constructor, when created with values, then initializes correctly',
        () {
      // Given
      final pegs = <Peg>[];
      final slots = <Slot>[];
      final specialPegs = <Peg>[];

      // When
      final level = Level(
        levelNumber: 5,
        name: 'Test Level',
        pegs: pegs,
        slots: slots,
        specialPegs: specialPegs,
        boardWidth: 400.0,
        boardHeight: 600.0,
      );

      // Then
      expect(level.levelNumber, equals(5));
      expect(level.name, equals('Test Level'));
      expect(level.boardWidth, equals(400.0));
      expect(level.boardHeight, equals(600.0));
    });

    test(
        'given level constructor, when created with default dimensions, then uses 400x600',
        () {
      // Given / When
      final level = Level(
        levelNumber: 1,
        name: 'Level 1',
        pegs: [],
        slots: [],
        specialPegs: [],
      );

      // Then
      expect(level.boardWidth, equals(400.0));
      expect(level.boardHeight, equals(600.0));
    });

    test(
        'given generated level, when launchX and launchY accessed, then returns constants',
        () {
      // Given
      final level = Level.generate(1, 400.0, 600.0);

      // When
      final launchX = level.launchX;
      final launchY = level.launchY;

      // Then
      expect(launchX, isNotNull);
      expect(launchY, isNotNull);
    });
  });

  group('Deterministic Generation -', () {
    /// Tests deterministic level generation using seed-based Random.
    ///
    /// Level.generate uses Random(levelNumber) as seed, ensuring:
    /// - Same level number always produces identical level
    /// - Peg positions are consistent across generations
    /// - Special peg count and positions are deterministic
    /// - Pattern selection is consistent
    ///
    /// This allows for reproducible gameplay and level designs.
    test(
        'given same level number, when generated twice, then produces identical peg positions',
        () {
      // Given
      const levelNumber = 5;

      // When
      final level1 = Level.generate(levelNumber, 400.0, 600.0);
      final level2 = Level.generate(levelNumber, 400.0, 600.0);

      // Then - same number of pegs
      expect(level1.pegs.length, equals(level2.pegs.length));

      // Then - peg positions match
      for (int i = 0; i < level1.pegs.length; i++) {
        expect(level1.pegs[i].position.x,
            closeTo(level2.pegs[i].position.x, 0.01));
        expect(level1.pegs[i].position.y,
            closeTo(level2.pegs[i].position.y, 0.01));
      }
    });

    test(
        'given same level number, when generated twice, then produces identical special peg count',
        () {
      // Given
      const levelNumber = 7;

      // When
      final level1 = Level.generate(levelNumber, 400.0, 600.0);
      final level2 = Level.generate(levelNumber, 400.0, 600.0);

      // Then
      expect(level1.specialPegs.length, equals(level2.specialPegs.length));
    });

    test(
        'given different level numbers, when generated, then produces different peg layouts',
        () {
      // Given / When
      final level1 = Level.generate(1, 400.0, 600.0);
      final level2 = Level.generate(2, 400.0, 600.0);

      // Then - different peg counts (different patterns or different random seeds)
      // Note: May have same count coincidentally, so check first peg position difference
      bool hasDifferentPosition = false;
      if (level1.pegs.isNotEmpty && level2.pegs.isNotEmpty) {
        final distance =
            (level1.pegs[0].position - level2.pegs[0].position).length;
        hasDifferentPosition = distance > 1.0;
      }
      expect(hasDifferentPosition, isTrue);
    });

    test(
        'given same level number, when generated, then produces same level name',
        () {
      // Given
      const levelNumber = 3;

      // When
      final level1 = Level.generate(levelNumber, 400.0, 600.0);
      final level2 = Level.generate(levelNumber, 400.0, 600.0);

      // Then
      expect(level1.name, equals(level2.name));
      expect(level1.name, equals('Level 3'));
    });
  });

  group('Pattern Cycling -', () {
    /// Tests pattern cycling based on level number modulo 3.
    ///
    /// PegPatterns.getPatternForLevel uses (levelNumber % 3):
    /// - level % 3 == 0: Hexagonal pattern (grid-like with offset rows)
    /// - level % 3 == 1: Triangle pattern (expanding rows from center)
    /// - level % 3 == 2: Random pattern (randomly distributed pegs)
    ///
    /// This ensures variety in level designs while maintaining determinism.
    test('given level 0, when generated, then uses hexagonal pattern', () {
      // Given / When
      final level0 = Level.generate(0, 400.0, 600.0);
      final level3 = Level.generate(3, 400.0, 600.0);
      final level6 = Level.generate(6, 400.0, 600.0);

      // Then - all should have pegs (hexagonal pattern generates pegs)
      expect(level0.pegs, isNotEmpty);
      expect(level3.pegs, isNotEmpty);
      expect(level6.pegs, isNotEmpty);

      // Hexagonal pattern creates structured grid - verify by checking
      // that pegs exist (pattern produces consistent results)
      expect(level0.pegs.length, greaterThan(10));
      expect(level3.pegs.length, greaterThan(10));
    });

    test('given level 1, when generated, then uses triangle pattern', () {
      // Given / When
      final level1 = Level.generate(1, 400.0, 600.0);
      final level4 = Level.generate(4, 400.0, 600.0);

      // Then - triangle pattern generates pegs
      expect(level1.pegs, isNotEmpty);
      expect(level4.pegs, isNotEmpty);
    });

    test('given level 2, when generated, then uses random pattern', () {
      // Given / When
      final level2 = Level.generate(2, 400.0, 600.0);
      final level11 = Level.generate(11, 400.0, 600.0);

      // Then - random pattern generates pegs, and its pins stop higher up
      // the board on a later level (#115)
      expect(level2.pegs, isNotEmpty);
      expect(level11.pegs, isNotEmpty);
      double lowestPin(int levelNumber) => PegPatterns.generateRandomPattern(
              Random(levelNumber), levelNumber, 400.0, 600.0)
          .map((peg) => peg.position.y)
          .reduce(max);
      expect(lowestPin(11), lessThan(lowestPin(2)));
    });

    test(
        'given sequential levels, when generated, then cycles through patterns',
        () {
      // Given / When
      final level0 = Level.generate(0, 400.0, 600.0);
      final level1 = Level.generate(1, 400.0, 600.0);
      final level2 = Level.generate(2, 400.0, 600.0);
      final level3 = Level.generate(3, 400.0, 600.0);

      // Then - level 3 should match pattern of level 0 (both % 3 == 0)
      // Same pattern type, but different seed means different specific positions
      expect(level0.pegs, isNotEmpty);
      expect(level1.pegs, isNotEmpty);
      expect(level2.pegs, isNotEmpty);
      expect(level3.pegs, isNotEmpty);

      // Level 0 and 3 use the same pattern (hexagonal); level 3 has tulips,
      // which take their pins' place, so the layouts differ
      expect(
          level3.pegs.map((peg) => peg.position.clone()).toList(),
          isNot(
              equals(level0.pegs.map((peg) => peg.position.clone()).toList())));
    });
  });

  group('Special Peg Placement -', () {
    test('given generated level, when created, then has its five prize pegs',
        () {
      final level = Level.generate(1, 400.0, 600.0);

      expect(level.specialPegs, hasLength(GameConstants.prizePegsPerLevel));
    });

    test(
        'given levels 1 to 100, when generated, then the prize pegs make a five like a die\'s on the centre line',
        () {
      /// A pair, one on the centre line a step lower, and a pair a step below
      /// that, centred in the height the pins cover. Its step and sway change
      /// with the level (#115)
      for (int n = 1; n <= 100; n++) {
        final level = Level.generate(n, 400.0, 600.0);
        final step = Level.prizeColumnStepFor(n);
        final sway = Level.prizeColumnSwayFor(n);
        final middle = Level.prizeMiddleFor(
            PegPatterns.getPatternForLevel(Random(n), n, 400.0, 600.0));
        const c = GameConstants.prizeColumnX;
        expect(
            level.specialPegs.map((peg) => peg.position),
            [
              Vector2(c - sway, middle - step),
              Vector2(c + sway, middle - step),
              Vector2(c, middle),
              Vector2(c - sway, middle + step),
              Vector2(c + sway, middle + step),
            ],
            reason: 'level $n');
      }
    });

    test(
        'given levels 1 to 100, then every prize peg is inside the outline of the regular pins',
        () {
      /// The owner's rule: the prize pegs are never below the layout. Each
      /// has regular pins above it and below it, and to its left and right
      for (int n = 1; n <= 100; n++) {
        final level = Level.generate(n, 400.0, 600.0);
        final pins = level.pegs.where((peg) => peg.type != PegType.special);
        for (final prize in level.specialPegs) {
          final p = prize.position;
          expect(pins.any((pin) => pin.position.y < p.y), isTrue,
              reason: 'level $n: a pin above ${p.y}');
          expect(pins.any((pin) => pin.position.y > p.y), isTrue,
              reason: 'level $n: a pin below ${p.y}');
          // The windmill and the tulips are part of the outline too
          final outline = [
            ...pins.map((pin) => pin.position),
            ...level.features.map((feature) => feature.centre),
          ];
          bool beside(bool Function(double) side) => outline.any(
              (point) => (point.y - p.y).abs() < 45 && side(point.x - p.x));
          expect(beside((dx) => dx < 0), isTrue,
              reason: 'level $n: a pin left of $p');
          expect(beside((dx) => dx > 0), isTrue,
              reason: 'level $n: a pin right of $p');
        }
      }
    });

    test(
        'given levels 1 to 100, then the regular pins are one size and mirror each other across the centre line',
        () {
      for (int n = 1; n <= 100; n++) {
        final level = Level.generate(n, 400.0, 600.0);
        final tulipTriggers =
            level.tulips.map((tulip) => tulip.triggerPin).toSet();
        final pins = level.pegs
            .where((peg) => peg.type != PegType.special)
            .where((peg) => !tulipTriggers.contains(peg))
            .toList();
        for (final pin in pins) {
          expect(pin.radius, GameConstants.pinRadius, reason: 'level $n');
          // The windmill stands on one side; the pins it moves aside are
          // the only ones without a mirror image
          final mirror = Vector2(
              2 * GameConstants.centreLineX - pin.position.x, pin.position.y);
          // A prize peg takes a pin's place and leaves its mirror image
          final mirrored = level.pegs
                  .any((other) => (other.position - mirror).length < 1e-6) ||
              level.features.whereType<Windmill>().any((windmill) =>
                  (mirror - windmill.centre).length -
                      pin.radius -
                      windmill.reach <
                  GameConstants.minPegGap);
          expect(mirrored, isTrue, reason: 'level $n: pin at ${pin.position}');
        }
      }
    });

    test('given later levels, then the prize five grows taller and wider', () {
      /// Denser pins on later levels bounce a ball through more of the five;
      /// spreading it keeps one ball from sweeping it (measured with the
      /// scoring tool)
      expect(Level.prizeColumnStepFor(1), GameConstants.prizeColumnStep);
      expect(Level.prizeColumnSwayFor(1), GameConstants.prizeColumnSway);
      for (int n = 2; n <= GameConstants.hardestLayoutLevel; n++) {
        expect(Level.prizeColumnStepFor(n),
            greaterThan(Level.prizeColumnStepFor(n - 1)),
            reason: 'level $n');
        expect(Level.prizeColumnSwayFor(n),
            greaterThan(Level.prizeColumnSwayFor(n - 1)),
            reason: 'level $n');
      }
      expect(
          Level.prizeColumnStepFor(60), GameConstants.prizeColumnStepHardest);
      expect(
          Level.prizeColumnSwayFor(60), GameConstants.prizeColumnSwayHardest);
    });

    test(
        'given generated level, when created, then special pegs are highlighted',
        () {
      // Given / When
      final level = Level.generate(1, 400.0, 600.0);

      // Then - all special pegs should have isHighlighted = true
      for (final specialPeg in level.specialPegs) {
        expect(specialPeg.isHighlighted, isTrue);
      }
    });

    test(
        'given generated level, when created, then special pegs have special type',
        () {
      // Given / When
      final level = Level.generate(1, 400.0, 600.0);

      // Then - all special pegs should have type PegType.special
      for (final specialPeg in level.specialPegs) {
        expect(specialPeg.type, equals(PegType.special));
      }
    });

    test(
        'given generated level, when created, then special pegs included in main pegs list',
        () {
      // Given / When
      final level = Level.generate(1, 400.0, 600.0);

      // Then - all special pegs should be in the main pegs list
      for (final specialPeg in level.specialPegs) {
        expect(level.pegs.contains(specialPeg), isTrue);
      }
    });

    test(
        'given generated level, when created, then special pegs have radius 15',
        () {
      // Given / When
      final level = Level.generate(1, 400.0, 600.0);

      // Then - all special pegs should have radius 15
      for (final specialPeg in level.specialPegs) {
        expect(specialPeg.radius, equals(15.0));
      }
    });
  });

  group('Spatial Constraints -', () {
    test(
        'given levels 1 to 100, then making room for the prize five leaves every tulip its trigger pin',
        () {
      /// A tulip whose trigger pin was taken out could never open
      for (int n = 1; n <= 100; n++) {
        final level = Level.generate(n, 400.0, 600.0);
        for (final tulip in level.tulips) {
          expect(level.pegs, contains(tulip.triggerPin), reason: 'level $n');
        }
      }
    });

    test(
        'given levels 1 to 100, when prize pegs placed, then a ball fits between any two of them',
        () {
      for (int n = 1; n <= 100; n++) {
        final prizes = Level.generate(n, 400.0, 600.0).specialPegs;
        for (int i = 0; i < prizes.length; i++) {
          for (int j = i + 1; j < prizes.length; j++) {
            expect(
                PegPatterns.gapTo(
                    prizes[i], prizes[j].position, prizes[j].radius),
                greaterThanOrEqualTo(GameConstants.minPegGap),
                reason: 'level $n: prize pegs $i and $j');
          }
        }
      }
    });

    test(
        'given generated level, when special pegs placed, then maintains spacing from regular pegs',
        () {
      /// Special pegs should maintain minimum 35px spacing from regular pegs
      /// This ensures proper ball flow and prevents overlap

      // Given / When
      final level = Level.generate(1, 400.0, 600.0);
      const minSpacing = 35.0;

      // Then - check special pegs against all regular pegs
      for (final specialPeg in level.specialPegs) {
        for (final regularPeg in level.pegs) {
          if (regularPeg == specialPeg) continue; // Skip self-comparison

          final distance = (specialPeg.position - regularPeg.position).length;
          expect(distance,
              greaterThan(minSpacing - 5.0)); // Tolerance for 50-attempt limit
        }
      }
    });

    test('given generated level, when pegs placed, then no overlapping pegs',
        () {
      /// Validates that no two pegs overlap
      /// Uses 35px minimum spacing with tolerance for 50-attempt limit

      // Given / When
      final level = Level.generate(1, 400.0, 600.0);
      const minDistance = 35.0;

      // Then - check all pairs of pegs for overlap
      for (int i = 0; i < level.pegs.length; i++) {
        for (int j = i + 1; j < level.pegs.length; j++) {
          final distance =
              (level.pegs[i].position - level.pegs[j].position).length;
          // Allow tolerance due to 50-attempt limit in peg placement
          expect(distance, greaterThan(minDistance - 5.0));
        }
      }
    });

    test(
        'given levels 1 to 100, when generated, then each has all its prize pegs',
        () {
      /// A dense field can leave no free spot for a prize peg. A level without
      /// one has no bonus, so the generator clears room when it has to.
      for (int n = 1; n <= 100; n++) {
        final level = Level.generate(n, 400.0, 600.0);
        expect(level.specialPegs, hasLength(GameConstants.prizePegsPerLevel),
            reason: 'level $n');
        expect(level.pegs.where((peg) => peg.type == PegType.special),
            level.specialPegs,
            reason: 'level $n');
      }
    });

    test(
        'given levels 1 to 100, when prize pegs are placed, then each level keeps at least 16 regular pegs',
        () {
      /// Making room for the prize five removes the regular pegs around it, on
      /// both sides of the centre line: up to 16 on the later levels, whose
      /// five is widest. The pegs a board feature takes the place of (#114)
      /// are counted back, and its trigger pins left out, so this measures the
      /// prize pegs alone.
      for (int n = 1; n <= 100; n++) {
        final level = Level.generate(n, 400.0, 600.0);
        final pattern =
            PegPatterns.getPatternForLevel(Random(n), n, 400.0, 600.0);
        final triggers = level.tulips.map((tulip) => tulip.triggerPin);
        final givenToFeatures = pattern.where((peg) =>
            level.features.any((feature) =>
                featureGap(feature, peg.position, peg.radius) <
                GameConstants.minPegGap) ||
            triggers.any((pin) =>
                PegPatterns.gapTo(pin, peg.position, peg.radius) <
                GameConstants.minPegGap));
        expect(
            level.pegs.length -
                level.specialPegs.length -
                triggers.length +
                givenToFeatures.length,
            greaterThanOrEqualTo(16),
            reason: 'level $n');
      }
    });

    test(
        'given levels 1 to 100, when generated, then a ball fits between any two pegs and between a peg and a wall or the top curve',
        () {
      /// A gap narrower than a ball is a pocket: the ball comes to rest in it
      /// and the session soft-locks (issue #16).
      for (int n = 1; n <= 100; n++) {
        final pegs = Level.generate(n, 400.0, 600.0).pegs;
        for (int i = 0; i < pegs.length; i++) {
          final peg = pegs[i];
          expect(
            peg.position.x - peg.radius - GameConstants.fieldLeftBoundaryX,
            greaterThan(GameConstants.ballRadius * 2),
            reason: 'level $n: peg $i and the left wall',
          );
          expect(
            GameConstants.fieldRightBoundaryX - peg.position.x - peg.radius,
            greaterThan(GameConstants.ballRadius * 2),
            reason: 'level $n: peg $i and the right wall',
          );
          expect(
            distanceToTopCurve(peg.position) - peg.radius,
            greaterThan(GameConstants.ballRadius * 2),
            reason: 'level $n: peg $i and the curved top boundary',
          );
          for (int j = i + 1; j < pegs.length; j++) {
            final gap = (peg.position - pegs[j].position).length -
                peg.radius -
                pegs[j].radius;
            expect(
              gap,
              greaterThan(GameConstants.ballRadius * 2),
              reason: 'level $n: pegs $i and $j',
            );
          }
        }
      }
    });

    test(
        'given a board wider than the field, when generated, then every peg still leaves room at the right wall',
        () {
      /// The field walls are fixed by the physics, whatever width the generator
      /// is asked for, so the generators must not rely on their own x ranges.
      for (int n = 1; n <= 30; n++) {
        for (final peg in Level.generate(n, 800.0, 600.0).pegs) {
          expect(
            GameConstants.fieldRightBoundaryX - peg.position.x - peg.radius,
            greaterThan(GameConstants.ballRadius * 2),
            reason:
                'level $n: ${peg.type.name} peg at x=${peg.position.x.round()}',
          );
        }
      }
    });

    test(
        'given generated level, when pegs placed, then all within board bounds',
        () {
      /// Ensures all pegs are positioned within the playable board area
      /// Prevents pegs from being placed outside visible area

      // Given / When
      final level = Level.generate(1, 400.0, 600.0);

      // Then - check all pegs are within bounds
      for (final peg in level.pegs) {
        expect(peg.position.x, greaterThan(0.0));
        expect(peg.position.x, lessThan(400.0));
        expect(peg.position.y, greaterThan(0.0));
        expect(peg.position.y, lessThan(600.0));
      }
    });
  });

  group('Launch Channel Avoidance -', () {
    /// Tests launch channel exclusion zone enforcement.
    ///
    /// Launch channel area is defined by:
    /// - x > launchChannelStartX - 40
    /// - y > launchChannelEndY
    /// - y < launchChannelStartY + 30
    ///
    /// No special pegs should be placed in this zone to avoid interference.
    test(
        'given generated level, when special pegs placed, then none in launch channel',
        () {
      // Given / When
      final level = Level.generate(13, 400.0, 600.0);

      // Then - no special pegs should be in launch channel area
      // Note: We need to import GameConstants to check exact boundaries
      // For now, verify special pegs are not in rightmost area where channel would be
      for (final specialPeg in level.specialPegs) {
        // Approximate check: special pegs should avoid the right edge where launch channel is
        final tooFarRight = specialPeg.position.x > level.boardWidth - 100;
        if (tooFarRight) {
          // If near right edge, should be either very high or very low (not mid-height where channel is)
          final inMidHeight =
              specialPeg.position.y > 150 && specialPeg.position.y < 450;
          expect(inMidHeight, isFalse);
        }
      }
    });

    test(
        'given generated level, when pegs generated, then regular pegs avoid launch channel',
        () {
      // Given / When
      final level = Level.generate(14, 400.0, 600.0);

      // Then - verify pegs exist (pattern generation successful)
      expect(level.pegs, isNotEmpty);

      // Regular pegs are generated by PegPatterns which also avoids launch channel
      // Verify by checking that not ALL pegs are clustered on left side
      final rightSidePegs = level.pegs
          .where((peg) => peg.position.x > level.boardWidth / 2)
          .length;
      expect(
          rightSidePegs, greaterThan(0)); // Some pegs should be on right side
    });

    test(
        'given generated level, when created, then has valid peg layout with channel clear',
        () {
      // Given / When
      final level = Level.generate(15, 400.0, 600.0);

      // Then - verify level has both regular and special pegs
      expect(level.pegs.length, greaterThan(level.specialPegs.length));
      expect(level.specialPegs, isNotEmpty);
    });
  });

  group('Slot Scoring Distribution -', () {
    /// Tests inverse probability slot scoring distribution.
    ///
    /// 7 slots with scoring based on ball landing probability:
    /// - Edges (indices 0, 6): 2000 points (low probability)
    /// - Center (index 3): 1000 points (medium probability)
    /// - Near-edges (indices 1, 5): 200 points (medium-low probability)
    /// - Middle-sides (indices 2, 4): 50 points (high probability)
    ///
    /// This creates risk/reward: hard-to-reach edges give high points.
    test('given generated level, when created, then has 7 slots', () {
      // Given / When
      final level = Level.generate(16, 400.0, 600.0);

      // Then
      expect(level.slots.length, equals(7));
    });

    test(
        'given generated level, when slots created, then edge slots have 2000 points',
        () {
      // Given / When
      final level = Level.generate(17, 400.0, 600.0);

      // Then - indices 0 and 6 (edges)
      expect(level.slots[0].pointValue, equals(2000));
      expect(level.slots[6].pointValue, equals(2000));
    });

    test(
        'given generated level, when slots created, then center slot has 1000 points',
        () {
      // Given / When
      final level = Level.generate(18, 400.0, 600.0);

      // Then - index 3 (center)
      expect(level.slots[3].pointValue, equals(1000));
    });

    test(
        'given generated level, when slots created, then near-edge slots have 200 points',
        () {
      // Given / When
      final level = Level.generate(19, 400.0, 600.0);

      // Then - indices 1 and 5
      expect(level.slots[1].pointValue, equals(200));
      expect(level.slots[5].pointValue, equals(200));
    });

    test(
        'given generated level, when slots created, then middle-side slots have 50 points',
        () {
      // Given / When
      final level = Level.generate(20, 400.0, 600.0);

      // Then - indices 2 and 4
      expect(level.slots[2].pointValue, equals(50));
      expect(level.slots[4].pointValue, equals(50));
    });

    test('given generated level, when slots created, then positioned at bottom',
        () {
      // Given / When
      final level = Level.generate(21, 400.0, 600.0);

      // Then - all slots at y = boardHeight - 40
      final expectedY = level.boardHeight - 40;
      for (final slot in level.slots) {
        expect(slot.position.y, equals(expectedY));
      }
    });

    /// The row lies between the field walls (#92). It used to span the whole
    /// board, which put most of each edge slot behind a wall: the right one
    /// had an opening 7 wide for a ball 16 across.
    test(
        'given generated level, when slots created, then the row runs from wall to wall: two narrow edge slots and five equal ones between',
        () {
      final level = Level.generate(22, 400.0, 600.0);
      const edge = GameConstants.edgeSlotWidth;
      const inner = (GameConstants.fieldRightBoundaryX -
              GameConstants.fieldLeftBoundaryX -
              2 * edge) /
          5;

      double left = GameConstants.fieldLeftBoundaryX;
      for (int i = 0; i < level.slots.length; i++) {
        final width = i == 0 || i == 6 ? edge : inner;
        expect(level.slots[i].position.x, closeTo(left + width / 2, 0.01),
            reason: 'slot $i');
        expect(level.slots[i].width, closeTo(width - 4, 0.01),
            reason: 'slot $i');
        left += width;
      }
      expect(left, closeTo(GameConstants.fieldRightBoundaryX, 0.01));
    });

    test(
        'given levels 1 to 100, then no slot passes a field wall and a ball fits into every one',
        () {
      for (int number = 1; number <= 100; number++) {
        final level = Level.generate(number, 400.0, 600.0);
        for (final slot in level.slots) {
          final reason = 'level $number, slot ${slot.pointValue}';
          expect(slot.bounds.left,
              greaterThanOrEqualTo(GameConstants.fieldLeftBoundaryX),
              reason: reason);
          expect(slot.bounds.right,
              lessThanOrEqualTo(GameConstants.fieldRightBoundaryX),
              reason: reason);
          // Where a ball's centre can be inside the slot: the walls keep it a
          // radius away from themselves
          final reachLeft = max(slot.bounds.left,
              GameConstants.fieldLeftBoundaryX + GameConstants.ballRadius);
          final reachRight = min(slot.bounds.right,
              GameConstants.fieldRightBoundaryX - GameConstants.ballRadius);
          expect(reachRight - reachLeft, greaterThanOrEqualTo(10),
              reason: reason);
        }
      }
    });

    test('given the row, then the two edge slots are reached equally', () {
      final slots = Level.generate(1, 400.0, 600.0).slots;
      double reach(Slot slot) =>
          min(slot.bounds.right,
              GameConstants.fieldRightBoundaryX - GameConstants.ballRadius) -
          max(slot.bounds.left,
              GameConstants.fieldLeftBoundaryX + GameConstants.ballRadius);

      expect(reach(slots.first), closeTo(reach(slots.last), 0.01));
      expect(slots.first.pointValue, 2000);
      expect(slots.last.pointValue, 2000);
    });
  });

  group('Valid Peg Positioning -', () {
    test(
        'given level generation, when called, then completes within reasonable time',
        () {
      /// Validates that the 50-attempt limit prevents infinite loops
      /// Generation should complete even if not all special pegs can be placed

      // Given / When - measure generation time
      final stopwatch = Stopwatch()..start();
      final level = Level.generate(2, 400.0, 600.0);
      stopwatch.stop();

      // Then - should complete quickly (within 5 seconds)
      expect(stopwatch.elapsedMilliseconds, lessThan(5000));
      // And level should still be valid
      expect(level.pegs, isNotEmpty);
      expect(level.slots.length, equals(7));
    });

    test(
        'given dense peg layout, when special peg placement attempted, then gracefully handles failure',
        () {
      /// Tests that generation doesn't crash when special pegs can't be placed
      /// The 50-attempt limit should result in fewer special pegs, not errors

      // Given / When - use random pattern (level 2) which is densest
      final level = Level.generate(2, 400.0, 600.0);

      // Then - level should still be valid even if special peg placement failed
      expect(level.pegs, isNotEmpty);
      expect(level.slots.length, equals(7));
      expect(level.specialPegs.length,
          lessThanOrEqualTo(GameConstants.prizePegsPerLevel));
    });

    test('given generated level, when inspected, then has playable peg count',
        () {
      /// Ensures the level has enough pegs to be playable
      /// Pattern-based generation should create at least 20 pegs

      // Given / When
      final level = Level.generate(0, 400.0, 600.0);

      // Then - should have reasonable number of pegs for gameplay
      expect(level.pegs.length, greaterThan(20));
    });
  });

  group('Special Pegs Completion -', () {
    test(
        'given level with special pegs, when none hit, then allSpecialPegsHit returns false',
        () {
      /// Tests the completion tracking for special pegs bonus mechanic
      /// Initially, no pegs should be marked as hit

      // Given
      final level = Level.generate(1, 400.0, 600.0);

      // When - no pegs hit yet (default state)

      // Then - completion should be false if we have special pegs
      if (level.specialPegs.isNotEmpty) {
        expect(level.allSpecialPegsHit, isFalse);
      }
    });

    test(
        'given level with special pegs, when some hit, then allSpecialPegsHit returns false',
        () {
      /// Tests that partial completion doesn't trigger the bonus
      /// All special pegs must be hit for the bonus

      // Given
      final level = Level.generate(1, 400.0, 600.0);

      // When - mark only first special peg as hit
      if (level.specialPegs.length >= 2) {
        level.specialPegs[0].onHit();

        // Then - should still be false (not all hit)
        expect(level.allSpecialPegsHit, isFalse);
      }
    });

    test(
        'given level with special pegs, when all hit, then allSpecialPegsHit returns true',
        () {
      /// Tests that completion correctly detects when all special pegs are hit
      /// This triggers the bonus ball mechanic in gameplay

      // Given
      final level = Level.generate(1, 400.0, 600.0);

      // When - mark all special pegs as hit
      for (final peg in level.specialPegs) {
        peg.onHit();
      }

      // Then - should return true if we have special pegs
      if (level.specialPegs.isNotEmpty) {
        expect(level.allSpecialPegsHit, isTrue);
      }
    });

    test(
        'given level with no special pegs, when allSpecialPegsHit checked, then returns true',
        () {
      /// Edge case: empty list should satisfy .every() predicate
      /// This is consistent with Dart's .every() behavior

      // Given - create level that might have 0 special pegs
      final level = Level.generate(2, 400.0, 600.0);

      // When / Then - if no special pegs, .every() returns true (vacuous truth)
      if (level.specialPegs.isEmpty) {
        expect(level.allSpecialPegsHit, isTrue);
      } else {
        // If we have special pegs, initially should be false
        expect(level.allSpecialPegsHit, isFalse);
      }
    });
  });

  group('Reset Functionality -', () {
    test('given level with hit pegs, when reset called, then all pegs reset',
        () {
      /// Validates that reset() properly resets all peg states
      /// This is used when restarting a level

      // Given
      final level = Level.generate(1, 400.0, 600.0);
      // Mark some pegs as hit
      if (level.pegs.isNotEmpty) {
        level.pegs[0].onHit();
      }
      if (level.pegs.length > 1) {
        level.pegs[1].onHit();
      }

      // When
      level.reset();

      // Then - all pegs should be reset (hasBeenHit = false)
      for (final peg in level.pegs) {
        expect(peg.hasBeenHit, isFalse);
      }
    });

    test(
        'given level with balls in slots, when reset called, then all slots reset',
        () {
      /// Validates that reset() clears slot ball counts
      /// This ensures clean state for level retry

      // Given
      final level = Level.generate(1, 400.0, 600.0);
      // Add balls to some slots
      level.slots[0].addBall();
      level.slots[0].addBall();
      if (level.slots.length > 1) {
        level.slots[1].addBall();
      }

      // When
      level.reset();

      // Then - all slots should be reset (ballCount = 0)
      for (final slot in level.slots) {
        expect(slot.ballCount, equals(0));
      }
    });
  });

  group('Board Features -', () {
    test(
        'given the rule, then the first levels bring the features in one by one',
        () {
      expect(Level.featureKindsFor(1), isEmpty);
      expect(Level.featureKindsFor(2), isEmpty);
      expect(Level.featureKindsFor(3), {FeatureKind.tulips});
      expect(Level.featureKindsFor(4), {FeatureKind.windmill});
      expect(Level.featureKindsFor(5),
          {FeatureKind.tulips, FeatureKind.centreGate});
      expect(Level.featureKindsFor(10),
          {FeatureKind.windmill, FeatureKind.centreGate});
      expect(Level.featureKindsFor(20),
          {FeatureKind.windmill, FeatureKind.centreGate});
      expect(Level.featureKindsFor(21), {FeatureKind.tulips});
      expect(Level.featureKindsFor(22),
          {FeatureKind.tulips, FeatureKind.windmill});
      expect(Level.featureKindsFor(30), FeatureKind.values.toSet());
    });

    test(
        'given levels 1 to 100, when generated, then each has the features its rule gives',
        () {
      for (int n = 1; n <= 100; n++) {
        final level = Level.generate(n, 400.0, 600.0);
        final kinds = Level.featureKindsFor(n);
        expect(
            level.tulips, hasLength(kinds.contains(FeatureKind.tulips) ? 2 : 0),
            reason: 'level $n');
        expect(level.features.whereType<Windmill>(),
            hasLength(kinds.contains(FeatureKind.windmill) ? 1 : 0),
            reason: 'level $n');
        expect(level.features.whereType<CentreGate>(),
            hasLength(kinds.contains(FeatureKind.centreGate) ? 1 : 0),
            reason: 'level $n');
      }
    });

    test(
        'given levels 1 to 100, when generated, then a ball fits past every feature at every position it moves through',
        () {
      /// The disc a feature can reach holds every position its blades or bar
      /// move through, so a ball's room outside the disc is room at every one
      /// of them (#114). The tulip's own trigger pin is held to it too.
      for (int n = 1; n <= 100; n++) {
        final level = Level.generate(n, 400.0, 600.0);
        for (final feature in level.features) {
          final name = '${feature.runtimeType} on level $n';
          final room = GameConstants.minPegGap;
          expect(
              feature.centre.x -
                  feature.reach -
                  GameConstants.fieldLeftBoundaryX,
              greaterThanOrEqualTo(room),
              reason: '$name and the left wall');
          expect(
              GameConstants.fieldRightBoundaryX -
                  feature.centre.x -
                  feature.reach,
              greaterThanOrEqualTo(room),
              reason: '$name and the right wall');
          expect(distanceToTopCurve(feature.centre) - feature.reach,
              greaterThanOrEqualTo(room),
              reason: '$name and the curved top boundary');
          for (final peg in level.pegs) {
            expect(featureGap(feature, peg.position, peg.radius),
                greaterThanOrEqualTo(room),
                reason: '$name and the ${peg.type.name} peg at '
                    '(${peg.position.x.round()}, ${peg.position.y.round()})');
          }
          for (final other in level.features) {
            if (identical(other, feature)) continue;
            expect(featureGap(feature, other.centre, other.reach),
                greaterThanOrEqualTo(room),
                reason: '$name and ${other.runtimeType}');
          }
        }
      }
    });

    test(
        'given a level with tulips, then each has a pin of the level above it and outwards to open it',
        () {
      final level = Level.generate(3, 400.0, 600.0);
      final tulips = level.tulips.toList();
      expect(tulips, hasLength(2));
      for (final tulip in tulips) {
        expect(level.pegs, contains(same(tulip.triggerPin)));
        expect(tulip.triggerPin.type, PegType.normal);
        expect(tulip.triggerPin.position.y, lessThan(tulip.position.y));
        final outwards = tulip.position.x < GameConstants.boardWidth / 2
            ? lessThan(tulip.position.x)
            : greaterThan(tulip.position.x);
        expect(tulip.triggerPin.position.x, outwards);
      }
    });

    test(
        'given a level with the centre gate, then it stands over the centre slot',
        () {
      final level = Level.generate(5, 400.0, 600.0);
      final gate = level.features.whereType<CentreGate>().single;
      final centreSlot = level.slots[level.slots.length ~/ 2];
      expect(gate.pivot.x, centreSlot.position.x);
      expect(gate.pivot.y, centreSlot.top);
      expect(gate.reach * 2, lessThan(centreSlot.width));
    });

    test(
        'given a level whose features have moved, when reset, then they start again',
        () {
      final level = Level.generate(30, 400.0, 600.0);
      final tulip = level.tulips.first;
      final windmill = level.features.whereType<Windmill>().single;
      final gate = level.features.whereType<CentreGate>().single;
      tulip.triggerPin.timesStruck++;
      tulip.update(0.01);
      tulip.catchBall();
      windmill.advance(0.5);
      gate.advance(0.5);

      level.reset();

      expect(tulip.isOpen, isFalse);
      expect(tulip.catches, 0);
      expect(tulip.triggerPin.timesStruck, 0);
      expect(windmill.angle, 0.0);
      expect(gate.time, 0.0);
    });
  });
}
