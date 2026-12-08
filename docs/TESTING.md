# Testing

## 1. Automated tests (headless)

```bash
~/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script tests/run_tests.gd
```

Result on 2026-12-08: **61 passed, 0 failed** (about 15 s).

| Area | What's checked |
|---|---|
| Tables | 81 cells × 20 peers, 27 units, bit tables, box indices |
| Solver | Solves a known puzzle; detects uniqueness; empty grid has many solutions; contradictory grid has none |
| Full grids | 25 random full grids are valid and distinct |
| Generator | 4 puzzles per difficulty (24 in total): exactly one solution, and the grader puts each in the requested difficulty |
| Logic soundness | 60 minimal puzzles: no technique ever places a wrong digit or removes a true candidate (audited step by step against the solution) |
| Transforms | 20 random symmetries keep the puzzle valid, unique, with the same clue count and difficulty |
| Puzzle bank | 600 bank puzzles: all unique and correctly graded; daily puzzle is the same for a given date and differs between dates |
| Session basics | Givens are locked; correct and wrong input; mistake counter; 3 mistakes end the game; full solution wins; no input after the game ends |
| Undo / notes | Notes toggle; placing a digit clears its own notes and that digit from peers' notes; undo/redo restore everything; erase; givens can't be erased; auto-fill notes |
| Hints | A wrong digit is corrected first; hints place correct digits; hinted cells are locked; repeated hints solve the puzzle |
| Modes | Mistake-free ends on the first mistake; Time Attack bonus time and expiry; auto-check off counts no mistakes |
| Save | Full round-trip through JSON (values, notes, mistakes, timer, hinted cells); corrupt saves rejected |
| Dates | Rollovers, leap day, weekday, ISO weeks across a year boundary, February lengths |

Other tools:

- `tools/check.sh`: parse-checks every GDScript file.
- `tests/bench.gd`: generation speed per difficulty (all under 0.5 s on an M1 Pro).
- `tools/shot.sh "<screen>[:k=v]" out.png ["expr|expr"] ["setting=value,..."]`:
  dev-only visual check. It launches the game, opens a screen, runs scripted actions,
  saves a screenshot, and reports any Control wider than the screen (`OVERFLOW`).

## 2. Scripted UI checks (desktop, dev hook)

Each was run and its screenshot reviewed:

| Flow | Result |
|---|---|
| Splash → Home; first-launch onboarding (3 pages, swipe, Skip) | ✅ |
| Difficulty sheet (6 levels, best times) | ✅ |
| Wrong digit on a given (shake, ignored); pencil notes; hint (hidden single + explanation + peer-note cleanup) | ✅ |
| Win: sweep animation → completion card (time, mistakes, hints, best, achievements) | ✅ |
| Mistake-free: one wrong digit → Game over card | ✅ |
| Pause: board hidden, Resume / Restart / Save & go home | ✅ |
| Daily: win → 3 stars → streak 1 → calendar shows the solved day | ✅ |
| Save on exit → relaunch → Continue card → resume with timer/values intact | ✅ (found and fixed a bug where the last autosave was lost on quit) |
| Rewarded ad overlay (countdown, reward only after completion) | ✅ |
| Purchase confirm dialog (demo store) | ✅ |
| Live theme switch (Dark + accent); locked premium accent falls back to Ocean | ✅ |
| 3×3 keypad + left-handed + XL text | ✅ (fixed keypad overlap) |
| All screens at XL text: no horizontal overflow | ✅ (fixed calendar overflow) |
| App backgrounded while a screen is loading | ✅ (fixed an auto-pause crash) |

## 3. Android device / emulator

```bash
tools/export_android.sh
adb install -r build/SudokuMaster.apk
adb shell monkey -p com.baniantreee.sudokumaster -c android.intent.category.LAUNCHER 1
```

Run on the Android 16 (API 36) arm64 emulator. See the results section at the end of
this file.

### Manual checklist for a real phone

- [ ] Install and launch; splash shows the branded gradient and then Home.
- [ ] Onboarding appears only on the first launch.
- [ ] Start Easy; tap cells; the selection slides smoothly; highlights are correct.
- [ ] Keypad: counts drop as digits are placed; a digit disappears once all nine are placed.
- [ ] Wrong digit: red, shake, vibration, mistake count goes up; the third mistake shows Game over.
- [ ] Second chance (ad) restores play; New game / Home work.
- [ ] Notes ON: digits toggle small notes; placing a digit clears related notes.
- [ ] Undo / Redo / Erase behave correctly.
- [ ] Hint: explanation banner; out of hints shows a rewarded-ad offer.
- [ ] Press Home mid-game: the game pauses; reopen and Continue shows the same state.
- [ ] Android Back: closes a dialog, sheet or pause first, then goes back a screen, and quits from Home.
- [ ] Switch the system to dark mode with Appearance = Auto: the app follows it.
- [ ] Daily: play today's puzzle; stars and streak; earlier days are playable; future days disabled.
- [ ] Weekly, Quick, Time Attack (countdown + bonus) and Mistake-free all start and finish.
- [ ] Stats update after games; advanced stats locked until Premium.
- [ ] Store: buy Premium (demo) → premium accents unlock, advanced stats appear, no interstitials.
- [ ] Settings persist after force-stopping the app.
- [ ] Airplane mode: everything still works.

### Results on the Android 16 emulator (API 36, arm64, 1080×2400), 2026-12-08

| Check | Result |
|---|---|
| Install signed release APK, cold launch | ✅ about 10 s first launch on the emulator (shader compile), faster after |
| Onboarding → Skip → Home; status bar and gesture bar insets respected | ✅ |
| New Game → difficulty sheet → Easy → board renders | ✅ |
| Wrong digit → red, mistake 1/3; hint corrects it with an explanation | ✅ |
| Android Back from a game → Home (app stays open) | ✅ after fix: one Back press was delivered twice, which quit the app |
| Home key mid-game → reopen → game auto-paused | ✅ |
| Force-stop → relaunch → Continue card (Classic · Easy · 00:17) → resumes the exact state | ✅ |
| Hint banner no longer shifts the board (floats over the info row) | ✅ after fix: taps were landing on the wrong cell |
| Sticky hover background on touch | ✅ fixed: hover styling disabled on mobile |
| Release build failing to load its main script (dev helper was in excluded `tools/`) | ✅ fixed: helper moved to `ui/` and loaded lazily |
