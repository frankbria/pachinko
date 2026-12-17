# Lessons

Patterns learned the hard way on this repo. Add an entry after any correction.

## 2026-10-10 — PR #8 (issue #1, verification baseline)

- **Regenerate mocks whenever a mocked class's public API changes.** The suite went from green to 84 failures because `GameState` gained members and the committed `*.mocks.dart` files were not regenerated; generated mocks throw on unknown members. Run `dart run build_runner build --delete-conflicting-outputs` and commit the result in the same pull request.
- **Run the whole suite, not just the tests for the file you touched.** The breakage went unnoticed for months because only targeted test files were run after each feature.
- **`flutter_test`'s `group()` has no `tags` parameter; `testWidgets()` does.** Tag individual tests. A plan written without a toolchain got this wrong.
- **A plan that was never executed against a real toolchain is a prediction.** The plan for issue #1 was written by reading code only. It was right about the cause and wrong about one API detail. Measure before trusting it.
- **Untracking a file with `git rm --cached` deletes it from every other checkout on the next pull.** For a file people need locally (for example `.claude/settings.local.json`), say so in the pull request and give the restore command.
- **Goldens that render time-dependent state cannot gate CI.** Special-peg shimmer reads `DateTime.now()` during paint, so two golden tests fail on every run. Inject a clock before relying on them.

## 2026-10-11 — PR #12 (issue #2, achievement toasts)

- **Reproduce every defect a plan lists before fixing it.** The plan for issue #2 named four defects. Three were real. The fourth (`_dismiss` calling `onDismissed` twice) did not reproduce: a second `AnimationController.reverse()` cancels the first one's future, which then never completes. A probe test that counted callbacks settled it in a minute.
- **Do not match short numeric text with `find.textContaining`.** `find.textContaining('1/2')` also matched the unlock date `10/11/2026`, so the test failed only on some calendar dates and only in CI's time zone. Use `find.text` for an exact label. To reproduce a date-dependent CI failure locally, run the test with `TZ=UTC`.
- **Never run `rm` with a wildcard, even in a git-ignored scratch directory.** Write to new file names, or delete files by explicit name. (Correction from Frank during this run.)
- **Bare `flutter analyze` is unusable locally.** It also analyzes the SDK checkout in `tools/flutter` and reports about 11,500 issues. Run `flutter analyze --no-fatal-infos --no-fatal-warnings lib test` until issue #10 adds an exclude.
- **A reviewer told "do not modify tracked files" may still run a code generator.** The cross-family reviewer ran `build_runner`, which rewrote the committed mocks; it restored them, but only by regenerating. Name `build_runner`, formatters and fixers explicitly in the review prompt, and check `git status` after every review.
- **The app can be demoed without a desktop toolchain.** This machine cannot build the Linux target. `flutter build web --no-tree-shake-icons`, serve `build/web` on localhost, and drive it with `agent-browser mouse move/down/up` by coordinates (Flutter web paints to a canvas, so there are no elements to click). Saved state lives in the browser's `localStorage` under `flutter.achievements` and can be seeded to set up a scenario.

## 2026-10-11 — PR #17 (issue #3, bonus ball spawn)

- **Simulate a gameplay change across many levels, not only the one in the plan.** The plan's tests check where bonus balls appear. Stepping the real `PhysicsEngine` over levels 1–30 showed something neither the plan nor the tests could: balls come to rest between pegs (2.4% of launched balls, 23% on level 5), and bonus balls now meet that bug because they finally touch pegs. Filed as #16. Ask what a fix newly exposes, not only whether it does what the issue says.
- **A probe test does not have to live in the repo.** From the package directory, `flutter test /absolute/path/probe_test.dart` resolves `package:pachinko_game/...` imports. Keep probes in a scratch directory: the tree stays clean, the full suite does not pick them up, and the same file runs against `master` in the main checkout for a before-and-after.
- **A state that cannot be reached by playing can still be shown.** Pump the real `PachinkoBoard` in a throwaway widget test, set up the state through `GameState`, and write a PNG with `matchesGoldenFile('<absolute path>')` under `--update-goldens`. Text is drawn as blocks by the test font; shapes and colours are real.
- **`flutter test` needs `-r failures-only` or `-r expanded` when its output is piped.** The default reporter rewrites one line with carriage returns, so `grep` returns the whole run as a single line.
- **`command | tail; echo $?` reports `tail`'s exit code.** Redirect the output to a file and read `$?` straight after the command when the exit code is the thing being checked.

## 2026-10-11 — PR #19 (issue #4, restart resets launcher)

- **Compile a plan's test code before trusting it.** The plan's two `GameState` tests used `Colors.white`, which is ambiguous in any file that imports both `flutter/material.dart` and `vector_math_64.dart` (both export `Colors`). Use `const Color(0xFF...)` there, as the rest of `game_state_test.dart` does. A compile error in one test file also hides that file's other tests from the RED run, so read the load errors before counting failures.
- **Target mutations by line number, not by "the nth occurrence of this text".** Deleting the first `_ballCountHighlighted = false;` removed the field declaration (a compile error that looks like a killed mutant), and the third `_ballLauncher.reset();` was the pre-existing one in `_updatePhysics`. Run `grep -n` first and confirm each mutation lands on a line the branch added.
- **Ask what a fix un-hides.** Resetting the launcher on `selectLevel`/`nextLevel` turned a soft-lock into a ball that carries over into the new level, because `loadLevel()` never cleared balls in play. A real-object probe run on the branch and on `master` showed both behaviours. Filed as #20.
- **The game screen's buttons move while a ball is in play.** At a 420x800 viewport the bottom row is Back (138) and Restart (281) when ready, and Back (102), Pause (210), Restart (317) while playing, all at y=764. The launcher is at (377, 590) and Play on the menu at (210, 304). A tap aimed at the ready-state Restart lands between two buttons during play.
- **Do a warm-up launch before a demo that reads the ball counter.** The first launch on a fresh origin unlocks "First Launch", and its toast covers the header for 3.5 seconds (issue #13). Each port is its own origin, so a second build served on another port starts with empty `localStorage`.
- **`pkill -f <pattern>` kills the shell that runs it when the pattern appears in that shell's own command line.** It took out the rest of a compound command and left one of two servers running. Find the pid with `ss -ltnp` and `kill` it.
- **A stale `.git/index.lock` in the main checkout can outlive a cross-family review.** The reviewer worked in its own copy under `/tmp/opencode` and left the worktree clean, but an empty lock dated inside its run blocked the post-merge `git pull`. Check `pgrep -x git` and the lock's mtime, then remove that one file.
- **Search for a method's callers by bare name, not with parentheses.** `grep "nextLevel()"` found no UI caller, and issue #20 and PR #19 said so. The Next Level button uses a tear-off, `onPressed: gameManager.nextLevel`, which has no parentheses. Both texts were corrected on 2026-10-10. (Correction found during the graphics review, #22.)
- **When an issue limits which files may change, documentation goes in the follow-up docs pull request.** The new rule for `CLAUDE.md` (transitions reset the launcher, effects are cleared in `_clearEffects()`) was held back from PR #19 and lands with these lessons, as in #15 and #18.

## 2026-10-10 — graphics review (issue #22)

- **Take a mock-up's geometry from the painter, not from a similarly named constant.** The neon parlor mock-up drew the launch channel's inner wall up to `launchChannelEndY` (110). The painter stops that wall at y = 135, and Frank rejected the mock-up because the mouth under the dome looked too narrow for a ball. Read the `draw*` method before drawing anything it draws. (Correction from Frank.)
- **Take a layout percentage from the pixels, and say what it measures.** Issue #22 first said the board uses about 57% of the screen height. Scanning one column of the screenshot for colour changes gave 68% for the board panel; 57% was the span from the dome to the top of the slots. The pegs span 24%. Name both ends of any measurement in the text.

## 2026-10-10 — PR #34 (issue #25, colour roles and the Oxanium font)

- **`FontWeight` does not drive a variable font's weight axis.** A probe test measured the same text width at w400 and w800 with the variable Oxanium file, and a different one only with `FontVariation('wght', 800)`. Existing code sets weight with `fontWeight:`, so the fix was to ship static instances: `uvx --from fonttools fonttools varLib.instancer <font> wght=700 --update-name-table`, declared with `weight: 700` in `pubspec.yaml`. Check the licence for a reserved font name before renaming or instancing a font.
- **Do not edit the working tree while a cross-family review is running.** The reviewer gets the diff inline but also reads the files, and it reported fixes made during its run as "stranded uncommitted". Commit first, or hold the edits until it finishes. Run mutation checks in a separate detached worktree (`git worktree add --detach`) for the same reason.
- **Make a mutation script match exact text and assert it occurs once.** A script that takes (file, exact text, replacement, test file) for each mutation, restores the file in a `finally`, and prints the survivors ran twelve mutations unattended with no wrong-line hits.
- **A wider font moves everything below it.** Under Oxanium the menu title wrapped to two lines and the Play button moved 93 px, so a scripted tap missed and two screenshots came out identical. Compare file sizes or look at the first capture before trusting a scripted sequence.
- **Wait about 20 seconds after `adb install` before the first screenshot.** Eight seconds caught the splash screen.
- **`gh` cannot attach an image to a pull request.** Screenshots go on the `pr-assets` branch, which holds no code, and the description links them by raw URL. The branch can be deleted once the pull requests that use it are merged.
- **Give the exact command with any analyzer count.** The description said "96 issues, down from 98"; the reviewer ran a different invocation and counted 107. The local command is `flutter analyze --no-fatal-infos --no-fatal-warnings lib test`.
- **Check that an acceptance criterion belongs to the slice before filing it.** Issue #25 first asked for the screens' literal text sizes to move onto the type scale, which is #32's work. It was corrected before implementation started.

## 2026-10-11 — PR #36 (issue #5, per-level score accounting)

- **A level past the first may not be finishable on a device.** Three attempts at level 2 on the emulator each ended with a ball at rest on a peg (#16). Show what happens at the end of a level with a probe test through the real services instead: `SharedPreferences.setMockInitialValues({})`, a real `StorageService`, `AchievementService.create(prefs)` and a real `GameManager`. Spend each ball with `gameState.launchBall(ball)` then `removeBall(ball)` and wait 40 ms for a loop tick; call `manager.resumeGame()` after `nextLevel()` to restart the loop. Run the same file from the main checkout for the behaviour on `master`.
- **Do not detect a stopped ball by comparing two screenshots.** Prize pegs shimmer, so the frames always differ. Time how long the Pause button stays on screen; a ball in play for more than 30 seconds has stopped.
- **Launch power is the length of the drag.** With `adb shell input swipe`, 70 to 120 px is a weak launch and 300 px or more is full power. Different powers reach different pegs, so vary it when one launch keeps ending in the same place.
- **Borrow a generated mock from another test's mocks file.** `import '../screens/high_scores_screen_test.mocks.dart' show MockStorageService;` gave `game_manager_test.dart` a storage mock without adding the class to its own `@GenerateMocks` list and regenerating.
- **Update the audit index when an issue closes.** The table in #7 still listed #4 as TODO a day after it merged. Change the row in the same step that files the loose ends.
- **Label an issue `needs-owner` when it waits on a product decision.** The label did not exist until #37 needed it. Issue discovery skips it and reports the issue as gated.

## 2026-10-11 — PR #40 (issue #6, game loop lifecycle)

- **A plan's claim that no test depends on a behaviour needs a run, not a search.** The plan for #6 named "a test asserts `canLaunchBall` is true with a ball in play" as a STOP condition. No test asserts it, and a search for the getter finds nothing wrong. Five `GameState` tests still depended on it: their setup launches a ball, forces the phase with `updatePhase(GamePhase.ready)` and launches again. Make the change and run the whole suite before believing the plan.
- **At a STOP condition, commit what does not depend on it, report on the issue, then ask.** Steps 1 to 4 were committed and green before the question went to Frank. His answer was none of the options offered: make the rule a setting (`GameState.singleBallLaunch`, on by default) and have the old tests turn it off. When a new rule collides with existing tests, offer "make it a setting" as an option.
- **Test every site of a repeated line, not one of them.** The plan's test covered the flag reset in `resetGame` only. The same line sits in `startGame`, `nextLevel` and `selectLevel`, and without it the next level could never end. A loop over the four transitions generates one test each, and the mutation run then kills all four.
- **Write a demo note after the command it describes.** A note quoted a popup position from an earlier run (y=559.1); the recorded run printed 559.2, and three Showboat entries had to be popped and redone. Timing-dependent numbers differ between runs.
- **Do not cut a reviewer's output at a heading matched from the start of a line.** opencode's narration ran straight into `## Review` on the same line, so `sed -n '/^## Review/,$p'` matched nothing and the PR comment was posted with only its title. Find the marker with a substring search and check the body's length before posting.
- **`pgrep -af` prints whole command lines, including another session's entire review prompt.** Use `pgrep -x <name>` or `pgrep -c`.
- **Read a compound command to the end before running it.** A stray `git checkout --detach` was appended to a command in the main checkout. It failed only because a stale `.git/index.lock` was in the way. During a worktree run, commands in the main checkout should only read.
- **The stale `.git/index.lock` came back, dated a minute before the review started.** So the reviewer is not its only cause. A commit in one worktree while `git worktree add` ran from a background shell is the likely one; this was not verified.
- **Game screen coordinates at 420x800 since the Oxanium change:** Play on the menu is at (210, 300), the launcher drag runs from (377, 590) to (377, 700), and Pause and Resume are at (210, 764). A ball takes up to 12 seconds to land.

## 2026-10-11 — PR #44 (issue #16, balls at rest between pegs)

- **When a generator changes, print what it produces on `master` and on the branch.** A probe that counted pegs and prize pegs per level, written to see how much the new spacing rule cost, showed that 30 of the first 100 levels on `master` had no prize peg at all, and that the fix would have made it 40. Nothing in the suite checked it: the tests that looked at prize pegs used level 1 and allowed zero.
- **Find the cause with a probe that says where, not only how many.** Printing the pegs each stuck ball was touching, and the gap between them, turned "2.4% of balls stick" into "every one is on two pegs less than a ball's width apart". That settled the choice the issue left open (guard, generator, or both) in favour of the generator alone.
- **Do not state a test's limit with the constant it guards.** The first version of the gap test required every gap to be at least `GameConstants.minPegGap`, so lowering the constant to 10 passed it. Assert the physical quantity (wider than the ball) and give the constant its own test.
- **A mutation that fails to compile is not a kill, and the script should say so.** One of fifteen mutations left a nullable variable unpromoted; the test file failed to load and the script printed KILLED. A failing entry that starts with `loading` is a compile error. This is the second time (see PR #19). Treat it as a survivor in the script.
- **`diff-cover` counts a line as changed when only its trailing whitespace changed.** Editing a block stripped the trailing spaces from blank and continuation lines nearby, and two old, unreachable lines showed up as uncovered new code. `git diff -w --stat` shows how much of a diff is whitespace.
- **A level can be played to the end unattended in the web build.** Thirty drags of the launcher 8 seconds apart finish a 20-ball round with its bonus; a drag while a ball is in play is ignored, so the extra ones cost nothing. Level tiles in the picker at 420x800 are 75 px apart starting at (97, 279); level 5 is at (97, 354).
- **Run the wider probe before deciding a safety net is unnecessary.** The tests cover levels 1 to 30. A copy of the probe over levels 31 to 300 (263,250 balls, 16 seconds) and of the layout probe over levels 1 to 3,000 is what supported shipping without a guard.

## 2026-10-11 — PR #48 (issue #9, golden tests)

- **Run a mutation check that fails golden tests in its own worktree.** The check ran in the branch's worktree right after the commits and left difference images in `test/widgets/failures/`. The cross-family reviewer found them, saw that they were newer than the commits and matched the committed baselines, and asked for changes on the grounds that the goldens might flake. Twenty clean runs and the timestamps settled it, at the cost of a second review pass. The directory is git-ignored, so `git status` does not show it.
- **Answer a reviewer in the same session.** `ask-opencode.sh -s <session id>` (the id is on the first line of the earlier call's stderr) took the evidence and returned a new verdict in about a minute. A fresh review would have taken five and started from nothing.
- **Before removing a stale `.git/index.lock`, look at what each git process is working on.** `pgrep -x git` counts every git on the machine; one was running in another repository for another session, and the lock was removed anyway because the command did not wait for the answer. Check `readlink /proc/<pid>/cwd` for each, and make the `rm` conditional on none of them being in this repository or its worktrees.
- **The lock appears during cross-family reviews, not before them.** Three more appeared in this run, each dated inside a review window, each empty. The earlier note that one was dated before a review started was probably the clock: timestamps printed by `date` and by `ls` in this environment disagree by minutes.
- **Showboat runs `exec` blocks with a different `python3`.** A script that imported Pillow worked from the shell and failed inside `showboat exec`. Use the interpreter's absolute path (`python3 -c "import sys; print(sys.executable)"`).
- **Golden baselines generated on this machine match on the GitHub runner.** Both are x86-64 Linux on Flutter 3.38.1 and the tests draw with the test font. All ten matched on the first CI run.
- **To show that something still animates, compare frames by pixel.** Six screenshots half a second apart, `ImageChops.difference` between neighbours, and the mean colour of the changed area gave "every frame differs, only around the prize pegs, dimming then brightening". Two screenshots side by side show nothing a reader can see.

## 2026-10-11 — PR #50 (issue #10, analyzer warnings)

- **The analyzer command is now `flutter analyze --no-fatal-infos`, with no path.** It works locally since `analysis_options.yaml` excludes `tools/flutter/**`: 89 issues, all info level, in a few seconds. The earlier lessons that give `flutter analyze --no-fatal-infos --no-fatal-warnings lib test` describe the state before this change.
- **An unused variable in a test is sometimes a missing assertion.** Eleven of twelve were dead captures and were removed. The twelfth, `initialVelocity`, sat beside a comment that was wrong (it said a random deflection is applied to a separating ball) and an assertion that only checked a sign. Read what the variable was for before deleting it.
- **`ln -s <target> <name>` puts the link inside `<name>` when `<name>` is already a directory.** The worktree had a tracked `tools/` directory, so the link meant to stand in for it became `tools/tools`, and `rm tools` refused. Check `test -e <name>` first, give `ln` the full destination path, and remove a link with `test -L <path> && rm <path>`.
- **Narrow an exclude to the thing being excluded.** The issue suggested `tools/**`; the SDK is at `tools/flutter`. The wider pattern applies in CI as well and would have hidden any Dart code later added under `tools/`. Caught by the cross-family review.
- **Decide on a reviewer's suggestions before opening the pull request.** A saved review can be reused for the post-PR pass only when the diff has not changed. Applying two one-line suggestions after the pre-PR review meant a second full review; applying them was still right, but it is a cost to weigh, and suggestions about files outside the diff can go in the docs pull request that follows.
- **Rebase a branch that has not been pushed when a docs pull request merges under it.** The lessons pull request for the previous issue changed the line next to one this branch changed in `CLAUDE.md`. Rebasing before the first push avoided a conflict at merge without breaking the rule against force-pushing.
- **This environment's clock runs slow against real time.** A goal check-in reported thirty minutes of waiting where `date` showed four. Do not judge whether a background review has stalled by `date`; compare the stream file's size between two checks.

## 2026-10-11 — PR #54 (issue #11, CI gates)

- **`flutter test --coverage` only records the libraries a test loads.** A new file that nothing imports is missing from `coverage/lcov.info`, and `diff-cover` skips a changed file it has no record for, so an untested new file passed the coverage gate. `test/all_libraries_loaded_test.dart` now imports every file under `lib/` and fails when one is missing. Found by the cross-family review, which reproduced it.
- **A file with no executable line has no coverage record even when it is loaded.** `lib/utils/constants.dart` is imported everywhere and absent from `lcov.info`. The reviewer's suggested fix (fail when a changed file is absent) would have failed every pull request that touches it. Check a suggested fix against the data before applying it.
- **`diff-cover` reads staged and unstaged changes, not untracked files.** To imitate a pull request that adds a file, `git add` it first, and `git reset` it afterwards.
- **To see a failure path run on the runner, use a throwaway draft pull request.** The artifact upload only runs when a step fails. A branch off the feature branch with one wrong golden baseline, opened as a draft titled DO NOT MERGE, showed the golden step failing and the artifact arriving in two minutes; then `gh pr close --delete-branch`. It keeps deliberate breakage out of the real pull request's history.
- **Get an action's commit from the API, never from memory.** `gh api repos/<owner>/<repo>/releases/latest --jq .tag_name`, then `gh api repos/<owner>/<repo>/commits/<tag> --jq .sha`.
- **The integration tests run on the emulator in about five minutes, and three fail.** `flutter test integration_test -d emulator-5554` builds the app once per test file. With no device it refuses to start, and in the host runner the audio plugin throws `MissingPluginException`. The three failures drag the launcher at board coordinates (#53).
- **Run `emulator -accel-check` before booting the emulator.** From this session it failed because `/dev/kvm` belonged to a group the session did not have, and the first attempt waited three minutes for a boot that was never coming. Starting it from a fresh session worked: put the command in a script and run `wsl.exe -d Ubuntu --cd / -- bash <script>`; `adb` from the original session then sees the device.
- **Pass a branch name to a workflow's shell through `env:`.** `${{ github.base_ref }}` expanded inside `run:` is pasted into the script; as an environment variable inside double quotes it is only ever data.

## 2026-10-11 — PR #57 (issue #13, toast position) and the PR for issue #14 (toast queue)

- **A position that is a number is tested at one screen size and one text size.** The first fix for #13 put the toast 112 px down on every screen and had four green tests. The cross-family reviewer measured it at 360x640, where it covered the menu's Play button, and at 1.6 times text size, where the header grew past it. When a layout fix is a constant, test it on a small phone and at double text size before calling it done, or measure the thing it depends on.
- **Let the screen that owns the content say where an overlay may go.** The toast overlay is above the Navigator and knows nothing about screens. `GameScreen` measures its header and calls `anchorToasts(this, height)`; everything else keeps the default. The anchor is owned, so a screen that finishes closing late cannot undo a newer one.
- **An ancestor cannot be rebuilt from a descendant's `dispose`, or from a layout notification.** Calling the overlay's `setState` from `GameScreen.dispose` throws "widget tree was locked"; `SizeChangedLayoutNotifier` sends its notification during layout, where it throws too. Both go through `WidgetsBinding.instance.addPostFrameCallback`.
- **A shared `LayerLink` was considered and rejected.** A `CompositedTransformFollower` would have followed the header with no measuring, but two game screens exist for a moment when the player goes back and straight into a new game, and a link with two targets asserts.
- **The test font is wider than the real one.** At 420 px wide the game header's row overflows by 18 px in a widget test and not on a device. Position tests use a 480x854 surface.
- **Fold an issue's lessons into the next pull request when the next issue is in the same area and does not restrict files.** It saves a docs pull request and a CI cycle; the lessons for #13 are in the pull request for #14.
- **Key a list item by its place in the sequence when the same value can appear twice.** The toast was keyed by the achievement's id, so the same achievement twice in a row reused a `State` that had already dismissed: invisible, never dismissing, and blocking the queue. A counter that advances on every dismissal gives each toast its own `State`.

## 2026-10-11 — PRs #59, #60 and the PR for issue #42 (level changes, background pause, idle loop)

- **Run one heavy job at a time on this machine.** A Gradle build, the emulator, a test run and a review at once, on a machine other sessions were also using, took the load average to 56: the emulator crashed, the WSL bridge timed out, a test run hit its timeout, and a profile build failed. Check `uptime` before starting a build or the emulator, and stop idle Gradle daemons with `android/gradlew --stop` (they hold about 1.5 GB).
- **Tell the opencode reviewer not to read outside the checkout.** It asked for permission to read the Flutter SDK in the main checkout, the request was rejected automatically, and the session ended after a few lines of narration with exit code 0 and no verdict. The prompt now says so.
- **When opencode's own probe says it is not answering, fall back to Codex at once.** `ask-opencode.sh --probe` exits 75 during an outage. `codex review --base origin/master --title "<criteria>"` reviews the branch; its answer is a short paragraph with no verdict line.
- **Prepare the next issue in its own worktree while a review runs, when it touches other files.** #20 and #41 were written and tested while #14 and #20 were with the reviewer, then rebased and pushed in turn. Do not do this with builds or the emulator (see the first point).
- **A profile build for the emulator is `flutter build apk --profile --target-platform android-x64 --no-tree-shake-icons`.** Without the last flag it fails on the non-constant `IconData` in the achievement model.
- **Measure CPU per thread from `/proc`, and expect no separate UI thread.** `/proc/<pid>/stat` fields 14 and 15 are the process's CPU ticks; `/proc/<pid>/task/*/comm` names the threads. This Flutter version runs Dart on the platform thread, so there is a `1.raster` thread and no `1.ui`; "everything except raster" is the Dart side.
- **On the emulator, rasterizing dominates, so a saving in Dart barely shows in the total.** Stopping the idle loop and the per-tick rebuilds cut the non-raster CPU of an idle game screen by about 40% and the total by about 18%, because the prize peg shimmer still redraws the whole board every frame in software. Report both figures and say which one a real device would feel.
- **A ticker that always runs makes every `pumpAndSettle` hang.** The board's peg ticker runs only while a peg is animating; a golden test that shows a shimmering prize peg pumps a fixed duration instead of settling.
- **Test repaint and rebuild separately.** `renderObject.debugNeedsPaint` right after a notification, before pumping, shows that something asked for a repaint. Comparing the `CustomPaint`'s painter object before and after shows whether the widget was rebuilt.
- **Remove a worktree's `test/**/failures/` images after regenerating goldens there.** They are git-ignored, so `git status` is clean, but a reviewer reads them as a failed run (see PR #48).

## 2026-10-11 — PRs #62 and #63 (issue #45, the top curve; issue #53, integration tests)

- **A sampled distance overestimates; use the exact one when the cost is the same.** The first check against the top curve took the nearest of 91 points. Codex pointed out that the true nearest point lies between samples, so a peg could pass that was too close. Distance to each segment between samples is exact for the polyline and costs no more.
- **A fingerprint of generated output proves "no level changed".** Hashing every peg of levels 1 to 300 before and after a change to the generator's check showed that the new rule rejected nothing that had been placed. Cheaper and stronger than reading diffs of layouts.
- **Read a background job's result before stopping what it depends on.** The emulator was killed while a run's output had not been read; the run had failed and the evidence of why was nearly lost. Read first, then stop.
- **An error thrown after a test completes fails the next thing the runner reports.** One integration run in three failed with a null check inside `just_audio`, raised after the test that caused it had finished. The cause was the app: sounds are not awaited, so a player disposed while loading threw into the zone. Look for unawaited futures in the app before blaming the test.
- **Integration tests use real time, so wait on a condition, never on a count of frames.** `pumpUntil` pumps until the game state says the ball has landed and fails with a message after a timeout. `pumpAndSettle` cannot be used on the game screen at all (see the lesson on tickers above).
- **On a device, widget coordinates are not board coordinates.** `tester.getRect(find.byType(PachinkoBoard))` gives where the board is; a drag at raw `GameConstants` coordinates misses it and the test launches nothing. A test that pumps frames after such a drag and asserts nothing passes for ever.
- **When Claude Code stops a job for low memory, do not start it again.** The emulator and a four-run test job were reaped while three other sessions were also busy on this machine (load average 190). Report it, stop idle Gradle daemons (`android/gradlew --stop` freed 2 GB), and move the heavy run to the CI runner.

## 2026-10-11 — PR #65 (issue #26, board materials)

- **A drawing change can kill the CI emulator with no message at all.** A radial gradient with three colours (and, separately, a two-colour one whose last stop was 0.45) made the runner's default emulator (320x640, SwiftShader) disappear about twenty seconds into play: `adb: device offline`, no test failure, no out-of-memory kill, nothing in the kernel log. The Pixel 7 profile on the same runner survived, so the screenshot run did not show it. Two two-colour passes draw the same sphere and are safe.
- **Isolate an emulator crash with a throwaway branch and a matrix.** A workflow with `on: push: branches: ['debug/**']` runs from the pushed commit without being on `master`. Each matrix job passed a different `--dart-define=DBG=<variant>` to `flutter test`, and the code switched on `String.fromEnvironment('DBG')`. Three rounds of about ten minutes, four variants each, went from "the branch kills it" to the one gradient. Delete the branch afterwards.
- **Log the host while the emulator runs.** A background `free -m` loop started in a step before the emulator, and `sudo dmesg` in an `if: always()` step after it, ruled out memory in one run.
- **When the reporter prints a burst of passes and a short total, the device died.** The GitHub reporter printed a tick for every remaining test in the same second and then "5 tests passed". The total is the truth; the ticks are not.
- **Screenshots can come from the runner.** `integration_test/screenshots.dart` under `flutter drive` captures frames from the render tree (`RenderView.debugLayer.toImage`) and returns them through `reportData['screenshots']`; the driver in `test_driver/` writes the files. `binding.takeScreenshot` needs the Android surface converted to an image view first, which changes how the app renders.
- **Do not create a `tools` symlink in a worktree.** `tools/` is a tracked directory there, so `ln -s … tools` makes `tools/tools`. Put the main checkout's Flutter on `PATH` and leave the worktree alone. (Second time; the first was during #11.)
- **A test that starts a real game must let the loop stop.** `GameManager.startGame()` starts a periodic timer; a widget test that never pumps time ends with "a Timer is still pending". Pump 50 ms once after showing the board.

## 2026-10-11 — the PR for issue #66 (audio disposal race)

- **A log line that appears in every run is a defect, not noise.** `AudioService: could not play …` was printed twice in every runner run after #53, always for the same two sounds at the same instant. That was the guard catching a player disposed in the middle of a load, at every test boundary. The copy of the error that the guard could not see failed a run later.
- **Catching an error from an unawaited future does not fix the ordering that causes it.** #53 caught the failure. The cause was `dispose()` not waiting for loads in flight, and the plugin also reports that through its own stream subscription, where no caller's `try` reaches.
- **Hold an async call open with a `Completer` to test an ordering.** `when(player.setAsset(any)).thenAnswer((_) => loading.future)` lets a test call `dispose()` in the middle of a load, check that nothing was disposed yet, then complete the load and check the rest.
- **`workflow_dispatch` works on any branch once the workflow is on the default branch.** `gh workflow run "Integration tests" --ref <branch>` ran the emulator suite ten times on a branch whose changes do not match the workflow's path filter.

## 2026-10-11 — the PR for issue #27 (the ball)

- **`Ball.update()` is not what moves a ball in the game.** `PhysicsEngine.updateBalls` integrates the ball's fields itself, and the launcher sets the position while the ball is in the channel. Anything that must happen once per step for every ball (the trail) belongs in `GameManager._updatePhysics`, not in the model's `update`.
- **`GameState.launchBall` only adds a ball in the `ready` phase.** A test or a script that wants several balls on the board at once gets one; the rest are dropped silently. Use `triggerSpecialBonus()` for many balls, or add one ball per test.
- **`gh pr merge --delete-branch` can leave `.git/index.lock` in the main checkout.** It happened after two merges in a row. Confirm no git process is running (`pgrep -x git`), remove the lock by its full path, then pull.
- **`git add -N` on a new file makes `git stash` refuse.** ("Entry … not uptodate. Cannot merge.") Nothing is lost; commit first and then rebase.
- **Screenshot what chance will not give you by setting it off in the script, and say so.** The bonus needs every prize peg hit; `integration_test/screenshots.dart` calls `triggerSpecialBonus()` half way through its round, with a comment.
- **To learn whether a class is mocked, grep for `class Mock<Name> `, or run the generator and look at `git status`.** A grep for `MockBall` filtered through another pattern missed `test/services/physics_engine_test.mocks.dart`, the plan and the pull request both said `Ball` was not mocked, and the CI gate from #11 failed the first push. The issue had said to regenerate; do it whenever a mocked class might have changed.

## 2026-10-11 — the PR for issue #28 (prize pegs and bonus)

- **A flag that means two things hides a bug.** `Peg.isAnimating` is true both for a prize peg's shimmer and for a hit pulse, and `renderColor` flashed towards white whenever it was set with `pulseProgress` below 1. An unhit prize peg has `pulseProgress` at 0, so it was drawn 70% white all the time: the "pale disc" in the graphics review. The flash now also needs `hasBeenHit`.
- **Draw a scrim under what should stay bright.** The bonus announcement was the last thing painted, so its wash sat over the confetti and the bonus balls and turned blue confetti green. It is drawn after the pegs and before the balls.
- **Put the drawing you must police in its own file.** "Only role colours" cannot be tested on one method of a large painter. `board_static_layer.dart` and `board_effects.dart` are small enough that a test can read the source and reject `Colors.` and `Color(`.
- **Slicing a file by `index()` of a short string finds substrings.** `s.index("  });")` matched inside `"    });"` and left a stray brace in a test file. Anchor on a whole line, with its newline.

## 2026-10-11 — the PR for issue #29 (composition)

- **Measure before promising space.** The issue said the height saved in the header would go to the board. On a phone the board is as wide as the screen, so the width sets its size: the header went from 120 to 59 logical pixels on a Pixel 7 and the playfield did not grow at all. The panel grew, and the gain became an empty strip. Write the numbers into the plan before the design, not after.
- **Record the "before" figure while the old code is still in the worktree.** The layout test was written and run against the old header first; its output gave the 120 and 694.3 that the test now compares against.
- **A disposed `TextPainter` takes its `Paragraph` with it.** A test that reads `paragraph.longestLine` from a recorded `drawParagraph` fails with "native peer has been collected" if the code disposed the painter after painting. Either the test does not measure the text, or that painter is left to the garbage collector.
- **A mock with no default answers breaks on every new getter the code reads.** Reading `level.levelNumber` in the static layer failed 41 mocked board tests with `MissingStubError`. Stub it in `setUp`, and prefer what is already stubbed (`level.pegs`) when it carries the same information.
- **Do not push a branch that is stacked on an unmerged one.** After the base is squash-merged the stacked branch must be rebased, and a pushed branch would then need a force push. Keep it local until the base lands.

## 2026-10-11 — the PR for issue #46 (scoring measured)

- **A measurement can be run on an old commit by copying one file into a checkout of it.** The simulation uses only API that both commits share, so the same file ran in a detached worktree at the commit before #44 and at `master`. Check the signatures on both sides first (`git show <commit>:path | grep`).
- **Measure the thing next to the thing you were asked about.** The question was what #16 did to scores. The same run showed that no round on either commit reaches 50,000, so two achievements cannot be won; that was the more useful finding.
- **A tool that asserts nothing does not belong under `test/`.** CI would run it on every push and learn nothing. It is in `tool/`, with its command in `CLAUDE.md`.

## 2026-10-11 — the PR for issue #39 (settings and multi-ball launch)

- **Keep one gate, and make it tell the whole truth.** The launcher refuses a second ball while it carries the first, so a launch attempted then did nothing even without `launcherBusy`. But the board reads `GameState.canLaunchBall` to decide whether to start a drag and show the power meter, and it would have shown them for a launch that could not happen. A mutation that removed the flag survived until the test asserted the gate itself.
- **A state that looks like another needs a flag, not a guess.** Pause was "phase `ready` with a ball in play". That stopped working the moment a mode allowed launching with a ball in play. `isPaused` says it.
- **Changing a rule means changing the test that pinned the old one, in the open.** One test asserted that with the setting off a ball could be launched while paused. The issue asks for the opposite. The test was rewritten, with a comment saying what changed and why, and named in the pull request.
- **Adding a button to a fixed column can overflow a screen you are not looking at.** A sixth menu button overflowed the 800x600 test surface by 48 pixels, which is also a small phone on its side. The menu scrolls now.
- **`SharedPreferences.setMockInitialValues({})` gives a real in-memory store.** Two `GameManager`s built over the same instance show "survives a restart" without a mock.

## 2026-10-11 — the PR for issue #32 (the other screens)

- **Contrast can be tested for a whole screen at once.** Every `Text` and `Icon` ends up as a `RichText` whose span carries its resolved colour. Walking its ancestors for fills (`ColoredBox`, `DecoratedBox`, `Material`), blending them down to the first opaque one, gives what is behind it; the WCAG ratio follows. Five mutations that dimmed one text each, on five different screens, were all caught.
- **A dialog asks its content for its natural size, and a grid has none.** A `GridView` with `shrinkWrap` inside an `AlertDialog` throws on layout. Give the grid a fixed box and choose the column count and aspect ratio so that every tile fits it at a phone's width.
- **`Provider.of<T>` finds a provider registered as `T?`.** The app registers `AchievementService?` and a screen asks for `AchievementService`; it works once the value is there. It looked like a defect and was not.
- **Leave a file that another open branch rewrites.** `game_screen.dart` still names `Colors.white` twice; the board stack rewrites the lines around them. It is cleaned up when the two meet, not here.

- **A limitation you can name is often a defect you can fix.** The first version said, as a known limitation, that a manager built before storage had loaded would not read or save the setting, "as high scores already work". The reviewer called it a defect, and it was the same one for both. `attachServices` and a proxy provider fixed it for the setting and for the scores. A test store that answers only when the test lets it made the race reproducible.

## 2026-10-11 — the PR for issue #30 (feedback and round summary)

- **A scratch script's loop needs an exit you have checked.** A render script spent its balls with `launchBall` in a `while` loop; the launch was refused, nothing changed, and the test ran until the tool timed it out. Then `pgrep -f <name>` matched the shell that was running it and killed that too. Bound scratch runs with `timeout`, and match processes with a bracketed pattern (`[s]cratch_render`).
- **A test that survives a mutation is checking a coincidence.** "Prize pegs collected" passed with every peg counted, because the level in the test had exactly as many prize pegs as the test collected; "Replay" passed when wired to Next Level, because both leave twenty balls and no score. Each needed one assertion about the thing that differs.
- **Compute a summary from the state at the end, not from a log kept during play.** The slots already count their balls and the pegs know they were hit, so the round summary is a pure read of `GameState`. Nothing new is recorded while the game runs, and nothing new has to be reset.
- **An answer that arrives late needs a guard.** Whether a score is a new best comes from storage, asynchronously. By then the player may have pressed Replay or left; the result is dropped unless the same round is still on screen, and the manager is not told to notify after it is disposed.
- **"The same round" has to be something you can compare.** The first guard for that late answer only checked that the manager was still alive. The reviewer's case: Replay, finish again, and the first round's answer lands on the second round's summary. Each round is counted now, and an answer is kept only if its number is still the current one. A test needs a storage double that answers when told to.
- **A flag that an animation clears is not a record of what happened.** The summary read `specialBonusTriggered` for its bonus line. That flag belongs to the announcement and clears after 2.5 seconds, so any round that went on longer reported no bonus. The pegs keep the fact (every prize peg collected); the summary reads them.
- **State that lives on an object is cleared by that object's reset.** `Slot.glow` was put out by a loop in `GameState`, and `Slot.reset()` left it lit. The slot clears it now, as a peg clears its own hit state, and the loop is gone: one place, not two.
- **A long mutation run checks that every mutation applies before it starts.** After the review fixes one entry's text no longer matched, and the script stopped ten minutes in. It now asserts all of them up front and can start from a given entry.

## 2026-10-11 — the PR for issue #31 (the launcher)

- **Measure the empty space before choosing where a label goes.** "Beside the channel, clear of the pegs" had no obvious place: the channel is 10 pixels from the board's edge. Generating 300 levels gave the peg field's real extent (no peg edge below y = 412 or right of x = 342), and the label went left of the launch box, below that line. The test then checks every power against every level's pegs.
- **A ramp through three colours is two gradients stacked.** The channel's light is cyan to violet in its lower half and violet to magenta in its upper half, each a two-colour gradient, which also keeps to the rule the CI emulator imposes.
- **A held drag is how to screenshot a state that only exists mid-gesture.** `tester.startGesture`, `moveTo`, capture, then `up()`; the power meter is only drawn while the board thinks a drag is in progress.

## 2026-10-12 — the PR for issue #52 (info-level lints to zero)

- **`dart fix --apply` edits more than Dart.** Its summary listed `pubspec.yaml: missing_dependency - 1 fix`: it had added two packages with `any` under the wrong heading, one of them already declared. Read the tool's summary before the diff, and put back what was not asked for.
- **A line that only logs is still a changed line to the coverage gate.** Turning five `print` calls into `debugPrint` changed three lines inside `catch` blocks that no test reached, and the gate read 50%. Each needed a test of the failure it reports. That is the gate working: the handlers had never been run.
- **Some failures cannot be raised from where you stand; find one that can.** A real `AudioPlayer` does not throw from its constructor in a unit test: its failure arrives later, on a future. A pool size of -1 makes the same `try` throw at once, and the test says in a comment what it stands in for.
- **When a count reaches zero, make it a gate the same day.** With no info-level lints left, CI's analyzer step dropped `--no-fatal-infos`. A `print` added on purpose fails the new command and passed the old one.

## 2026-10-11 — the PR for issue #33 (level bands)

- **Put the constraint on a palette in a test before choosing the colours.** Every role colour has to keep a 3 to 1 contrast on every band's felt, lit and shaded. The slate of the 50 slot is the weakest, which caps a felt's luminance at about 0.05; the four felts were chosen under that line and the test passed first time.
- **To test a gradient's colours, rasterize and read a pixel.** A recorded `Paint` shows that a shader is set and nothing about its colours. `Picture.toImage` inside `tester.runAsync`, then `toByteData`, gives the felt's real colour at a point with nothing else on it.
- **A slice that needs the owner's approval of its content is opened, not merged.** The bands and their colours are a proposal; the pull request says so and waits.

## 2026-10-12 — the PR for issue #80 (dart format, gated)

- **The formatter can create lints.** Formatting wrapped eight one-line `if (x) return;` statements onto two lines, and the analyzer then asked for braces on each. Run the analyzer after the formatter, not only before; `dart fix --apply` adds the braces.
- **Which formatter style you get depends on the package's language version.** The issue feared the tall style of Dart 3.7 and later. `pubspec.yaml` says `sdk: ^3.5.4`, so the formatter used the classic style. Check before estimating the diff: raising the SDK constraint later will reformat everything again.
- **A formatting commit must keep its hash to be ignorable.** `.git-blame-ignore-revs` names a commit. A squash merge gives the work a new hash, so this pull request was merged with a merge commit, the one time that is the right choice here.
- **Check whether generated files already agree with a gate before excluding them.** The plan was to keep the mocks out of the format check. The generator already writes them in the formatter's style, so they are inside it, and the mock freshness step and the format step cannot disagree.

## 2026-10-12 — the PR for issue #81 (the bonus is capped)

- **Do not narrow the search that looks for copies.** The first search for the bonus formula left out `lib/widgets`, to skip noise, and so missed a third copy: the board's announcement would have said "+35 BALLS!" while 15 dropped. The reviewer found it. Search all of `lib/` for the expression (`~/ 2`), then discard by reading.
- **A formula written twice will be changed once.** The bonus size was `5 + level ~/ 2` in the game state, with a literal 5, and again in the round summary, with the constant. The cap went into one function that both call, and a test compares what the summary reports with what the game state drops, so they cannot part again.
- **Choose a cap by what it leaves alone.** Fifteen is the bonus at level 20, the last level the picker shows, so the levels a player reaches from the menu play exactly as before and only the open-ended ones above them change. The simulation shows it: levels 1 to 20 unchanged, 34 balls a round above level 40 where there were 48.
- **Run a noisy measurement twice before reading a difference into it.** Two runs of the same code differed by up to three points in the share of rounds with a bonus. The cap's effect is far outside that; a one-point change would not have been.

## 2026-10-12 — the PR for issue #82 (two achievements a round can reach)

- **A stored copy of a definition outlives the definition.** Achievements were saved whole, text included, and loading replaced the definition with the saved object. Lowering a threshold would have left every existing player reading "Score 50,000+" beside a rule of 20,000. Loading now takes only what the player did (progress, the unlock date); the rest comes from the code.
- **A threshold nobody can reach is found by measuring, not by reading.** 50,000 looked reasonable in the source. The simulation's best of 1,200 rounds was 38,650. The new values are its 90th and 99th percentiles, and the tool now prints the share of rounds that reach each, so the next retune shows at once if they have drifted.
- **Write the text from the number.** The descriptions are built from the two constants, so the rule and what the player is told cannot part.

## 2026-10-12 — the PR for issue #85 (Combo King and Lucky Shot can be won)

- **A rule can be impossible twice over.** Combo King asked for five prize pegs where a level has four at most, and nothing called the method that would have unlocked it. Lucky Shot asked one ball for 5,000 where a slot pays 2,000, and nothing called its method either. Fixing the rule alone would have left both unwinnable. A test now reads the sources and fails if a `track*` method has no caller.
- **Put a count where the fact is known.** Only the physics engine knows which ball hit which peg, so the ball's count of prize pegs is kept there, in one line, and the manager only compares it. Working it out afterwards from the list of pegs hit would have been a guess whenever two balls were in play.
- **"All of none" is true.** `every` on an empty list is true, and a ball that collected nothing has collected all zero prize pegs. No generated level has none, but the comparison guards it, and a test removes the guard to see it fail.
- **A mocked collaborator makes every new read a test change.** The engine now reads a peg's type and the manager a level's prize pegs; five tests built on `MockPeg` and `MockLevel` needed a stub each. The new tests here use the real objects.
- **"The first ball" is a ball, not a moment.** The first version of Lucky Shot asked whether any ball had left play yet. The reviewer's case: the first ball sets off the bonus before it lands, and a bonus ball lands first, winning the achievement or taking it away. The manager now keeps the ball itself and waits for that one.
- **A lesson written down is not yet a habit.** Two days of this file say that state on an object is cleared by that object's reset (`Slot.glow`, issue #30). The new counter on `Ball` was left out of `Ball.reset()` all the same, and the reviewer found it. When adding a field to a model, read its `reset` in the same edit.
- **Measure a new rule before shipping it.** The simulation says Combo King comes in about one round in nine and Lucky Shot in about one in ten: neither impossible nor automatic.

## 2026-10-12 — the PR for issue #37 (high scores above level 20)

- **Ask the store what it holds; do not assume a range.** Scores for level 21 and up were saved and never shown, because the screen and the total looped from 1 to 20 while Next Level has no upper limit. `levelsWithScores()` reads the stored keys, so a level that exists is a level that is listed.
- **A shared setup line can carry a whole file of mocked tests across an API change.** The screen now asks one more question of the storage service. One stub in `setUp`, answering "levels 1 to 20", kept all of the existing mocked tests as they were. The new behaviour is tested with a real in-memory store.
- **A deferral is a decision that can be revisited by the person who made it.** This issue was marked for v2 by the owner. It was built when the owner said so, not before, and the two questions it had left open were asked at the same time.

## 2026-10-12 — the PR for issue #89 (the app builds in profile and release mode again)

- **Nothing had ever built the app the way a release is built.** Tests and debug builds do not compile ahead of time or drop unused icons from the font. `Achievement.fromJson` made an `IconData` from a stored number, which only that step refuses, so 750 green tests sat on an app that could not be released. It was found by putting a build on a phone. CI now has a job that builds in profile mode.
- **Check the real target before calling something verified on it.** Every screenshot and integration run of the last two days was a debug build on an emulator. The one check that needed the real thing, #64, found two defects in its first half hour.
- **Do not store what the code already knows.** The icon, name, description and reward were written to storage and read back, then thrown away since #82. Reading back only what the player did removes the run-time icon, and the reason it existed.
- **Parse everything, then assign.** `restoreFrom` set the progress and then parsed the date. A stored entry with a good number and a bad date threw halfway, the service skipped it, and the progress stayed, agreeing with nothing. The reviewer found it. Read every value into a local first; set the fields last.
- **A second adb server on the same machine answers for the first.** WSL forwards localhost, so the Windows `adb.exe` was talking to the Linux adb server and listed no devices while the phone was plugged in and authorised. Stop the Linux server before using the Windows one, or move the phone to TCP and use one server only.

## 2026-10-12 — the PR for issue #90 (every bounce off a pin sounds and flashes)

- **One flag was doing two jobs.** `hasBeenHit` meant "a prize peg is collected" and also "this pin has had its flash and sound". The second job made every pin fall silent after its first bounce, and on a phone the owner heard it as sound dropping out. The first hit still collects; feedback now answers every hit.
- **A person playing found in a minute what 750 tests and three reviewers had not.** Nothing was failing: the code did what it said. Whether what it says is right is a question for someone holding the game.
- **Feedback that repeats needs a pause, measured in time.** A ball lying on a pin touches it on every frame. The pin answers again 0.15 seconds after its last answer, on the clock its flash already runs on; a test lays a ball on a pin for 0.3 seconds and counts two or three sounds, not nineteen.

## 2026-10-12 — the PR for issue #92 (the slot row lies between the walls)

- **A picture that disagrees with the physics is a bug even when the physics is right.** The slots were laid across the whole board and the walls across the playfield, so the right 2,000 slot was drawn 53 wide with a 7 wide way in. Nothing failed; the game scored as designed. The owner, looking at it, said it looked impossible, and was nearly right.
- **Read where the rule is enforced before describing it.** The issue as first written said balls reach the edge slots by drifting under the foot of a wall. The walls are only drawn that far; in the physics they run to the bottom. The description was corrected before the plan.
- **Simulate the options, then ask.** Six widths were measured before the owner was asked to choose. One of them, 22, moved the slots into view without moving the odds at all, which made the choice easy and left the achievement thresholds alone.
- **A fix can delete its neighbour's workaround.** The static layer clipped its drawing to the board because the old edge slots' light spilled past the sides. With the row inside the walls nothing spills, and the clip and the test's allowance for it are gone.

## 2026-10-12 — the PR for issue #96 (a launched ball rides the dome)

- **A scripted path next to a physics engine is two sets of rules.** The launcher carried the ball round a quarter circle that was not the dome, so for a few frames the ball was drawn outside the boundary the physics enforces everywhere else. The launcher now stops at the top of the channel; one set of rules moves the ball from there.
- **Work out the condition before tuning the number.** The dome is close to a parabola, and a ball rides the underside of a parabola only while its sideways speed is above that of a projectile tracing the same curve, about 390 px/s here. That gave the launch speeds directly (350 to 850) and explained why the first try at 700 never rode: turning onto the dome costs a ball nearly a third of its speed.
- **A boundary that reflects cannot guide.** The dome reflected and damped, like the walls. Guiding is a different rule: remove the part of the velocity that points into the surface and keep the rest. A fast ball then follows the curve by itself and a slow one leaves it where gravity wins, with no special case for either.
- **Measure straight down only on flat ground.** The old check compared the top of the ball with the dome directly above it. At the dome's steep ends that is not the nearest point, and a ball could sit partly through it. The distance is now taken across the curve.
- **A change in play changes what a scripted run meets.** With balls reaching the whole field, the screenshot round unlocked more achievements, and a toast lay over the Back button the script tapped next: the tap dismissed the toast and the script was on the wrong screen. The script now waits for toasts to finish before it navigates. The integration workflow did not run for this change by its path filter and was started by hand; a change to how balls move should always run it.
- **Check a new way to aim for a sure thing.** Power now decides where the ball comes down, so every power was flown 600 times: no power puts more than about one ball in eight into a 2,000 slot.

## 2026-10-12 — the PR for issue #95 (a score popup is not drawn over the launcher's hint)

- **Two things drawn in one place need to know about each other.** The hint and the popups were each placed sensibly and landed on the same spot. The popup's bounds are now a function its drawing uses too, so the hint can ask where a popup is instead of guessing.
- **Look at the corners of a screenshot, not only at what the change was about.** The overlap was on the pictures for the slot row, beside the slots that were being checked. It had been there since the hint was written; nobody had been looking at that corner with a ball just landed.

## 2026-10-12 — the PR for issue #98 (a toast no longer lies over an app bar)

- **A rule written for the next screen was not applied to the screens already there.** `CLAUDE.md` said a screen with something at its top edge anchors its toasts. Only the game screen did; three screens with an app bar had been there all along. When a rule is written down, grep for everything it already covers.
- **A test script that waits for something to go away is reporting a defect.** The screenshot script failed because a toast swallowed its tap on Back. Making the script wait got the pictures; the player still had to press twice, and that was filed as its own issue the same hour.
- **An ancestor cannot be changed while its subtree is built or torn down.** The overlay sits above the Navigator, so a screen that anchors from `initState` or releases from `dispose` does it after the frame, and checks that what it is about to call is still mounted.

## 2026-12-16 — the fever music (#118, PR #135)

- **An incremental `flutter build` can leave new files in an asset directory out of the app.** `pubspec.yaml` lists `assets/music/` as a directory; after `fever_loop.m4a` and `fever_stinger.m4a` were added, two profile builds still held only `menu_loop.m4a`, so the phone played the old bonus sound and it looked like a bug in the game. CI builds from clean and was right. After adding a file to an asset directory, run `flutter clean` before building for a device, and check the APK holds it (`unzip -l build/app/outputs/flutter-apk/app-profile.apk | grep music`) before asking anyone to listen.
