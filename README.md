# Pachinko Game

[![CI](https://github.com/frankbria/pachinko/actions/workflows/ci.yml/badge.svg)](https://github.com/frankbria/pachinko/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![Follow on X](https://img.shields.io/twitter/follow/FrankBria18044?style=social)](https://x.com/FrankBria18044)

A pachinko game for Android, built with Flutter. You launch balls up a channel, they ride the dome and fall through a field of brass pins, and where they land is your score. The physics, the board and every effect on it are the game's own code: no game engine, one `Canvas`.

<p align="center">
  <img src="docs/images/gameplay.gif" width="320" alt="A round being played: balls launched at different powers, the bonus going off with confetti, and an achievement unlocking">
</p>

<p align="center"><em>A round on level 1. All five prize pegs are hit in time, the bonus drops five more balls and the fever doubles the slots, and an achievement unlocks.</em></p>

## Screenshots

<p align="center">
  <img src="docs/images/menu.png" width="19%" alt="The main menu">
  <img src="docs/images/round-in-play.png" width="19%" alt="Level 1 with a ball in play">
  <img src="docs/images/bonus.png" width="19%" alt="The bonus announcement over the board">
  <img src="docs/images/round-over.png" width="19%" alt="The summary at the end of a round">
  <img src="docs/images/achievements.png" width="19%" alt="The achievements screen">
</p>

The board changes colour every five levels. These are levels 1, 6, 11 and 16:

<p align="center">
  <img src="docs/images/band-midnight.png" width="19%" alt="Level 1, the Midnight band">
  <img src="docs/images/band-lagoon.png" width="19%" alt="Level 6, the Lagoon band">
  <img src="docs/images/band-plum.png" width="19%" alt="Level 11, the Plum band">
  <img src="docs/images/band-ember.png" width="19%" alt="Level 16, the Ember band">
</p>

## How a round plays

1. **Launch.** Drag the plunger at the bottom right and let go. The launch channel fills with light as the power builds. Power is how you aim: a soft launch drops the ball beside the channel, a full one flies under the dome to the far side, and while you drag, a mark on the dome shows where the ball will come down. The top rows of pins catch it there; below them the fall is luck.
2. **Fall.** From the top of the channel only the physics moves the ball. It bounces down through the pins, and each pin it hits flashes and sounds.
3. **Score.** The ball lands in one of seven slots:

   | 2000 | 200 | 50 | 1000 | 50 | 200 | 2000 |
   |:----:|:---:|:--:|:----:|:--:|:---:|:----:|

   The two 2,000 slots are against the walls and barely wider than the ball. About one ball in nine lands in one.
4. **Win the bonus.** Each level has five gold prize pegs set like the five on a die among the pins, with a lamp in the dome for each. Hit one and a gold bar under the lamps starts to run down: hit the rest before it empties, or the ones you hit light up again. The bar is long on level 1, where the bonus comes in about three rounds of four, and shorter each level to level 20, where it comes in about one in four. When you win it, the bonus drops extra balls from the top (5 on level 1, one more for every two levels, 15 at most) and starts a fever: for eight seconds of play every slot pays double.
5. **Finish.** A round starts with 20 balls. When the last one lands, the summary shows the level's score, how many balls landed in each kind of slot, the prize pegs you collected, what the fever paid, whether it is your best for that level, and the stars it won with how far it was from the next ("2 stars, 1,800 short of 3"). From there: replay, go on to the next level once it is open, or return to the menu.

## What is in the game

- **Levels without end.** Three peg layouts (triangle, random, hexagonal) take turns, each mirrored left to right, and Next Level has no upper limit. The layouts get harder up to level 20: the pins close in, the prize pegs spread out and the time to collect them shortens, so the bonus comes less often as it grows, and a later level does not simply pay more. The level picker shows the first 20 with your stars and best score on each.
- **Stars and locks.** Each level has a score for one, two and three stars, set so that about three rounds in five win one star, one in four two, and one in twenty all three. One star opens the next level; level 1 is always open, and a locked level cannot be started.
- **Board features.** From level 3 the board has things to aim at. A gold tulip opens when the pin above it is hit, and a ball that falls into it while it is open pays out two more balls. A brass windmill turns and throws balls aside, and on every fifth level a gate rocks over the centre slot, turning balls away while it is level and guiding them in while it is steep. Tulips come on odd levels and a windmill on even ones, and after level 20 the tulips are on every level.
- **A daily board.** Daily Board on the menu plays one board a day, the same for every player: its pins come from the date in UTC, so it changes at midnight UTC wherever you are, and the same launches land the same way on every phone. The menu shows your best on today's board and your streak of days played. Daily scores can be posted to a Google Play Games leaderboard; that is built but switched off until the game is set up in Play Console, and until then no score leaves the phone.
- **Four colour bands.** Midnight, Lagoon, Plum and Ember, five levels each, then round again.
- **18 achievements**, announced by a toast over whatever screen you are on. Some are milestones (First Launch, Marathon Runner), some take a good round (High Roller: 22,500 in one level), and some take luck or aim (Lucky Shot: the first ball of a round in a 2,000 slot; Combo King: every prize peg on a level with one ball).
- **High scores.** The ten best scores for each level are kept on the device.
- **One ball at a time, or not.** By default the next ball waits for the one in play to land. A setting turns that off, and then you can launch as many as you like. The recording above was made with it off.
- **Sound** for the launch, the pins, the prize pegs, the slots and the bonus: a pin sounds louder and higher the harder it is hit, and a slot by its value.
- **Music** by Frank Bria: a loop for the menu, one for a round that crossfades in when play starts, and a stinger into a fever loop when the bonus triggers. It drops low while the game is paused and a little under the round summary, and has its own volume in Settings.
- **Vibration** on a phone: a light tick for a pin, stronger for a prize peg, a 1,000 or 2,000 slot and the bonus.
- **Settings for comfort.** Sound can be turned off or made quieter, the music too, vibration turned off, the launcher moved to the left for a left-handed player (the board is drawn reflected and plays the same), and motion reduced: no confetti, prize pegs that glow without shimmering, and a short trail behind the ball. Reduced motion follows the phone's own setting until you change it.
- **A screen reader** hears the score, the balls left and the level, and where each ball lands ("1,000 points, centre slot").
- **Pause.** The game also pauses itself when the app goes to the background, and waits for you to resume.
- **A first round that teaches.** On your first round a ghost hand pulls the plunger to show the drag, until your first launch. The first time you hit a prize peg, a callout under the lamps says how many there are to hit before the bar runs out. Each shows once on a device. The game screen's help button pauses the game and opens How to Play.

## Run it

You need Flutter 3.38.1 (the version CI uses) and, for a phone or an emulator, the Android SDK.

```bash
git clone https://github.com/frankbria/pachinko.git
cd pachinko
flutter pub get

# On a connected Android device or a running emulator
flutter run

# In a browser
flutter run -d chrome
```

To build it:

```bash
# A release build, signed with a key that is made here and is good for nothing else
tool/throwaway_key.sh
flutter build appbundle --release

# A web build, written to build/web
flutter build web
```

The upload key for Google Play is not in the repository. The `Release bundle` workflow signs with it, from the repository's secrets: run it on `master`, and it uploads the bundle for Play Console as an artifact.

| Platform | Status |
|----------|--------|
| Android | The target. CI builds it on every pull request, and the integration tests run on an emulator. |
| Web | Works, and is used for demos in a browser. Not a release target. |

The repository has no project files for other platforms. `flutter create --platforms=<name> .` adds one.

## Development

```bash
flutter test --exclude-tags golden    # unit and widget tests
flutter test --tags golden            # golden image tests (baselines made on Linux)
flutter analyze                       # must report nothing
dart format lib test integration_test tool test_driver
```

- **Tests.** The unit, widget and golden image tests run on every pull request. The integration tests play the game on an Android emulator: `flutter test integration_test -d emulator-5554 --timeout 120s`.
- **CI gates**, in order: analyzer, formatting, generated mocks up to date, tests, coverage of at least 85% on the lines a pull request changes, and golden tests. A second job builds the release bundle with a throwaway key and checks it against Google Play's rules: no permissions, and native libraries that work with 16 KB memory pages.
- **Balance.** `flutter test tool/scoring_simulation_test.dart --dart-define=LEVELS=60 --dart-define=ROUNDS=20` plays whole rounds through the real generator, launcher and physics and prints where balls land, how often the bonus triggers and what rounds score. Run it before and after any change to levels, scoring or the bonus.
- **Workflow.** Work on a branch, use conventional commits (`feat:`, `fix:`, `docs:`), and open a pull request to `master`.

[CLAUDE.md](CLAUDE.md) is the full reference: every command, how the game's parts fit together, and the rules new code has to keep.

### Project layout

```
lib/
├── main.dart     # App start and providers
├── models/       # Ball, peg, slot, level, daily board, launcher, game state, achievements, high scores
├── services/     # Physics engine, game loop, audio, storage, achievements, the daily leaderboard
├── screens/      # Menu, game, high scores, achievements, settings
├── widgets/      # The board and its painter, effects, round summary, toasts
└── utils/        # Constants and colours, theme, peg layouts
test/             # Unit, widget and golden tests
integration_test/ # Tests and the screenshot script that run on a device
tool/             # The scoring simulation
docs/images/      # The pictures on this page
```

### The pictures on this page

The screenshots come from the `Screenshots` workflow, which runs `integration_test/screenshots.dart` on an Android emulator and uploads what it captures. The recording is the web build played in a browser at a phone's size. [CLAUDE.md](CLAUDE.md) says how to refresh both.

## License

[MIT](LICENSE). The sound effects have their own terms, listed in [`assets/sounds/LICENSING.md`](assets/sounds/LICENSING.md), the music is the author's ([`assets/music/LICENSING.md`](assets/music/LICENSING.md)), and the Oxanium typeface is under the [Open Font License](assets/fonts/OFL.txt).

Questions and bug reports: [GitHub Issues](https://github.com/frankbria/pachinko/issues).
