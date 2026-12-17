import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:pachinko_game/screens/game_screen.dart';
import 'package:pachinko_game/services/game_manager.dart';
import 'package:pachinko_game/utils/constants.dart';
import 'package:pachinko_game/utils/game_theme.dart';
import 'package:pachinko_game/widgets/pachinko_board.dart';

/// How the game screen divides a phone's height between the header, the
/// board's panel and the controls.
///
/// Measured on a Pixel 7's screen (412 x 915 logical pixels), with the real
/// theme and a real game.
void main() {
  /// Heights of the header and of the board's panel before issue #29, when
  /// the header was three stacked icon, value and label columns.
  const headerBefore = 120.0;
  const panelBefore = 694.3;

  Future<void> pumpGameScreen(WidgetTester tester, {int score = 0}) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final manager = GameManager();
    addTearDown(manager.dispose);
    manager.startGame();
    manager.gameState.addScore(score);
    await tester.pumpWidget(ChangeNotifierProvider<GameManager>.value(
      value: manager,
      child: MaterialApp(theme: buildGameTheme(), home: const GameScreen()),
    ));
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets(
      'given a Pixel 7 screen, then the header is one row and the board panel is taller than before',
      (tester) async {
    await pumpGameScreen(tester);

    final header = tester.getSize(find.byType(SizeChangedLayoutNotifier));
    final panel = tester.getSize(find.byType(PachinkoBoard));

    expect(header.height, lessThan(headerBefore / 2));
    expect(panel.height, greaterThan(panelBefore + 50));

    // One row: the three tiles sit side by side, and inside each the value
    // sits under its label
    final labels = [
      GameStrings.score,
      GameStrings.ballsRemaining,
      GameStrings.level
    ];
    final rows =
        labels.map((label) => tester.getCenter(find.text(label)).dy).toSet();
    expect(rows, hasLength(1));
    expect(tester.getCenter(find.text('20')).dy, greaterThan(rows.single),
        reason: 'the ball count under its label');
    expect(tester.getCenter(find.text('20')).dx,
        closeTo(tester.getCenter(find.text(GameStrings.ballsRemaining)).dx, 12),
        reason: 'the value centred under its label, not pushed against it');
  });

  testWidgets(
      'given a large system font, then every label is shown whole and inside its tile',
      (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpGameScreen(tester, score: 123456);

    expect(tester.takeException(), isNull);
    for (final label in [
      GameStrings.score,
      GameStrings.ballsRemaining,
      GameStrings.level
    ]) {
      final text = tester.widget<Text>(find.text(label));
      expect(text.overflow, isNot(TextOverflow.ellipsis), reason: label);
      final tile = tester.getRect(find.ancestor(
          of: find.text(label), matching: find.byType(AnimatedContainer)));
      // The FittedBox scales the label's paint, so measure what is drawn
      final drawn = tester.getRect(find
          .ancestor(of: find.text(label), matching: find.byType(FittedBox))
          .first);
      expect(tile.contains(drawn.topLeft) && tile.contains(drawn.bottomRight),
          isTrue,
          reason: label);
    }
  });

  testWidgets(
      'given a level in another band, then the panel around the board takes that band\'s colours',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final manager = GameManager();
    addTearDown(manager.dispose);
    manager.startGame(level: GameConstants.levelsPerBand + 1);
    await tester.pumpWidget(ChangeNotifierProvider<GameManager>.value(
      value: manager,
      child: MaterialApp(theme: buildGameTheme(), home: const GameScreen()),
    ));
    await tester.pump(const Duration(milliseconds: 50));
    BoxDecoration panel() => tester
        .widget<Container>(find
            .ancestor(
                of: find.byType(PachinkoBoard),
                matching: find.byType(Container))
            .first)
        .decoration! as BoxDecoration;

    expect(panel().color, GameConstants.levelBands[1].feltShade);

    // When the game moves to a level in the first band, the panel follows
    manager.startGame(level: 1);
    await tester.pump(const Duration(milliseconds: 50));
    expect(panel().color, GameConstants.levelBands[0].feltShade);
  });

  testWidgets('given a score of six digits, then it still fits its tile',
      (tester) async {
    await pumpGameScreen(tester, score: 123456);

    expect(tester.takeException(), isNull);
    expect(find.text('123456'), findsOneWidget);
    final tile = tester.getRect(find.ancestor(
        of: find.text('123456'), matching: find.byType(AnimatedContainer)));
    expect(tester.getRect(find.text('123456')).right,
        lessThanOrEqualTo(tile.right));
  });
}
