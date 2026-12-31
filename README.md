# Sudoku Master

An offline-first Sudoku game for Android, built with **Godot 4.7** and **GDScript**.
Portrait, 2D, clean minimal UI with light/dark themes. No internet needed to play.

## Features

- **Engine:** bitmask backtracking solver, randomised full-grid generator, clue carving
  with a uniqueness check, and a human-style logic grader for difficulty classification.
- **Six difficulties:** Beginner, Easy, Medium, Hard, Expert, Master. Every puzzle has
  exactly one solution.
- **Puzzle library: 10,000 numbered puzzles** in `data/library.json` (Beginner 1,500, Easy
  1,800, Medium 1,800, Hard 1,600, Expert 1,600, Master 1,700). Each is a distinct puzzle
  with exactly one solution, graded by the logic grader, and "Hard #1234" is the same
  puzzle on every device. New Game picks a random number you haven't solved; Home →
  Puzzle library lets you type a number or play the next unsolved one. Built by
  `tools/build_library.sh` (10 parallel workers, about 3 minutes).
- **600-puzzle bank** in `data/puzzles.json` still drives Daily, Weekly and Quick (each pick
  randomly transformed). If a difficulty is ever missing, puzzles are generated live.
- **Gameplay:** cell selection; row/column/box and matching-number highlighting;
  error detection; 5 lives per puzzle (each wrong digit costs one); undo/redo; erase; pencil notes (auto-removed when a
  digit is placed); logical hints that explain the technique; auto-check toggle; timer;
  pause and resume; hardware keyboard support.
- **Modes:** Classic, Daily Sudoku (calendar, stars, streak), Quick Challenge (about 20
  empty cells), Time Attack (countdown, +5 s per correct digit), Mistake-free (one life),
  Weekly Challenge (one Expert puzzle per ISO week), Killer Sudoku and seasonal events.
- **Killer Sudoku:** Home → Killer Sudoku, three levels. Dashed cages with their sum in
  the top-left corner; digits in a cage add up to the sum and never repeat. Easy: cages of
  2–3 cells and 8+ given digits. Medium: cages up to 4 cells, at most 6 givens. Hard: cages
  up to 5 cells and no givens. Cage-sum helper under the board lists the digit sets the
  selected cage can still use, and **Cage notes** writes them into the cage's notes
  (undoable). Repeats or wrong totals in a cage turn red; hints understand cages.
  `data/killer.json` holds 600 numbered Killer puzzles (200 per level, built by
  `tools/build_killer.sh`); the generator (`engine/killer.gd`) can also make them live.
  Every one is checked by `engine/killer_solver.gd`, a solver that knows cage sums (cage
  combinations, the 45 rule for rows/columns/boxes, naked and hidden singles), to have
  exactly one solution.
- **Seasonal events (offline, by the device date):** Pongal Harvest (Jan 10–20), Summer
  Sprint (Apr 15–May 31), Deepavali Lights (a week either side of Deepavali, dates for
  2025–2032 built in) and Christmas & New Year (Dec 18–Jan 6). Each event has 12 themed
  puzzles (classic and Killer, Easy to Expert, the same for everyone), its own drawn art
  and colours, a progress track, and a medal: 4 solved = bronze, 8 = silver, 12 = gold.
  Home shows the running event (or when the next one starts).
- **Medals and trophy case:** Achievements → Medals shows event medals and **monthly
  medals** for Daily Sudoku runs inside a month: 7 days in a row = bronze, 14 = silver,
  21 = gold (only dailies solved on their own day count). The Daily calendar shows the
  month's run.
- **Avatars:** 12 avatars drawn in code (fox, cat, owl, panda, bear, penguin, frog,
  bunny, tiger, elephant, robot, koala). Choose one from the Home top bar or Settings →
  Profile; it shows on Home. On the web build it is saved in the Baniantree account cloud
  save (with medals); the newer choice wins when devices disagree.
- **Letter Sudoku:** Settings → Letter Sudoku shows A–I instead of 1–9 on the board, keypad,
  notes and hints (same puzzles; A–I keys on a hardware keyboard).
- **Share puzzles:** pause → Share this puzzle copies a code (`SM-<level>-<81 digits>`);
  Home → Friend's puzzle pastes it. Only codes whose puzzle has exactly one solution are
  accepted, and the solution is rebuilt on the device.
- **Kids Mode:** a bold card on Home and its own Kids tab. 50 levels in 7 worlds that grow
  slowly: Number Line (one gap in a row or column) → Little Box → Number Square (rows and
  columns only) → 4×4 → 6×6 → 9×9 → Sudoku Champion (up to 48 gaps). Every gap can be
  worked out with simple steps (no guessing). No timer, lives, game over or ads. Stars:
  0 slips = 3, 1–2 = 2, more = 1. 2 stars opens the next level in a world; passing a set
  number of levels (4–5) opens the next world. After a level the next one starts by itself
  after a 4-second countdown, with a big "Stop for now" button. A coach cheers each step,
  and after slips the right number glows. Dark digits on pastel tiles for WCAG contrast.
  Source: engine/kids_levels.gd, screens/kids.gd, screens/kids_play.gd.
- **Warm-up:** before each new puzzle, three quick tasks (find the missing number in a
  row, finish a 3×3 box, a 4×4 mini Sudoku). No lives or timer; Skip is always on screen,
  and Settings → Warm-up before each puzzle turns it off.
- **Screens:** splash, onboarding (3 pages), home, difficulty sheet, game, pause,
  completion/game over, daily calendar, statistics, achievements (20), settings, store.
- **Progression:** played/won, win rate, best and average time, current and best win
  streak, perfect wins, mistakes, hints, per-difficulty and per-mode statistics, daily
  streak rewards (3/7/14/30 days), and achievement hint rewards.
- **Monetization (demo provider):** opt-in rewarded ads only — the player taps
  "Watch ad" for a hint, a life, +2 lives after the last one, +60 s in Time Attack, or a
  +2 hints bonus on the win screen. No interstitials. A Remove Ads purchase, and Premium
  (extra themes plus advanced stats). See
  [docs/MONETIZATION.md](docs/MONETIZATION.md).
- **Settings:** light/dark/auto theme, 5 accent colours (3 premium), sound, haptics,
  auto-check, highlights, auto-remove notes, timer, single-row or 3×3 keypad,
  left-handed layout, four text sizes.
- **Platform:** autosave on every move and when the app is backgrounded, Android back
  button support, safe-area insets (on the web build they come from CSS
  `env(safe-area-inset-*)` with `viewport-fit=cover`, so the iPhone app clears the status bar), responsive layout (phones and tablets).

## Run it

```bash
~/Applications/Godot.app/Contents/MacOS/Godot --path ~/Documents/Practice/sudoku-master
```

## Tests

```bash
~/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script tests/run_tests.gd
```

The suite has 134 checks covering the solver, generator, grader soundness, transforms,
the puzzle bank, the game model, saves, dates, share codes, Letter Sudoku, Kids levels,
the 10,000-puzzle library, Killer Sudoku (solver, generator, bank, game model),
seasonal events, medals and avatars. See [docs/TESTING.md](docs/TESTING.md).
`tests/killer_bench.gd` times the Killer generator.

## Build for Android

```bash
KEYS_DIR=~/path/to/android-signing-keys tools/export_android.sh        # signed release APK → build/SudokuMaster.apk
KEYS_DIR=~/path/to/android-signing-keys tools/export_android.sh aab    # Play Store bundle → build/SudokuMaster.aab (Gradle)
```

Signing uses `sudoku-master.keystore` from the private keys repo; `KEYS_DIR` is your clone of it.
Never copy the key into this repo.

Install on a device: `adb install -r build/SudokuMaster.apk`

## Project layout

```
autoload/   Store (save file), Settings, Th (theme), Sfx, Stats, Achievements,
            Monetization, Router (navigation, overlays, back button)
engine/     sudoku.gd (tables, transforms), solver.gd, logic_solver.gd (grader + hints),
            generator.gd, puzzle_bank.gd, puzzle_library.gd (10,000 numbered puzzles),
            killer.gd + killer_solver.gd (Killer Sudoku), seasons.gd (events + medals),
            profile.gd (avatars), game_session.gd (game model), date_util.gd
ui/         ui_kit.gd (widget factory), board.gd (custom-drawn board + Killer cages),
            dialog, sheet, toast, switch, onboarding, warmup, demo_ad, avatar.gd +
            avatar_picker.gd, medal.gd, event_art.gd (all drawn in code)
screens/    main (app shell), splash, home, game, daily, stats, achievements (+ medals),
            settings, store, event (seasonal event)
assets/     icon.svg, adaptive icon layers, 33 original SVG line icons, Android PNGs
data/       puzzles.json (tools/generate_bank.gd), library.json (tools/build_library.sh),
            killer.json (tools/build_killer.sh)
tools/      generate_bank.gd, generate_library.gd + build_library.sh, generate_killer.gd +
            build_killer.sh, make_icons.gd, export_android.sh, check.sh, shot.sh
tests/      run_tests.gd, bench.gd
docs/       TESTING.md, MONETIZATION.md, ASSETS_AND_LICENSES.md
```

## Difficulty grading

`LogicSolver` solves the way a person would, using only deductions, and records the
hardest technique it needs:

| Level | Techniques | Difficulty |
|---|---|---|
| 1 | Last digit, hidden single, naked single | Beginner (≥40 clues) / Easy |
| 2 | Locked candidates (pointing / claiming) | Medium |
| 3–4 | Naked/hidden pairs and triples | Hard |
| 5 | X-Wing, XY-Wing, Swordfish | Expert |
| 9 | None of the above suffices (needs chains or trial) | Master |

Regenerate the bank with
`godot --headless --path . --script tools/generate_bank.gd` (about 90 s), the library
with `tools/build_library.sh` (about 3 min) and the Killer bank with
`tools/build_killer.sh` (about 4 min). Both build scripts validate every puzzle again
before writing.
