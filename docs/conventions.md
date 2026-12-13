# Conventions

How code, tests, data and branches are handled in this repository. The design is in `docs/design.md`. These
conventions follow White Tally's; differences are marked.

## Engine and layout

- Godot 4.7.2, GDScript only, pinned in `project.godot` and CI. Use the same version on every machine.
- Renderer: GL Compatibility. Web export single-threaded.
- Potion is a git submodule at `addons/potion`, pinned to a tagged release (CI checks the pin): `v0.2.0` in phase
  1a, `v0.3.0` from phase 1b. Clone with `--recurse-submodules`, or run `git submodule update --init` after a plain
  clone. Never edit files under `addons/potion` here; kit changes are requested from the kit and arrive by updating
  the pin:

```bash
git -C addons/potion fetch --tags
git -C addons/potion checkout v<new>
git add addons/potion
# run the tests and the screenshot comparison, then commit: chore: update Potion to v<new>
addons/potion/tools/shots.sh before-after . tools/shots.txt v<old> v<new>
```

| Folder | Content |
|---|---|
| `sim/` | Rules (`SumBoard`), solver (`SumSolver`), generator (`SumGenerator`), game constants and puzzle store (`SumGame`). No scenes, no nodes, no UI. |
| `ui/` | Main screen (`main.gd`, extends `WhiteDayScreen`), board view (`board_view.gd`, extends `WhiteTileView`), texts (`strings.gd`). Depends on `sim/` and the kit, never the other way round. |
| `tools/` | Headless scripts: `build_puzzles.gd` (extends `WhitePrecompute`), `verify_puzzles.gd`, `par_golden.gd`, `measure.gd`, `ios_icons.gd`, `android_icons.gd`; the screenshot scenario file `shots.txt`. |
| `data/` | Precomputed puzzles: the pool `practice.json` (phase 1); `daily.json` from phase 2. |
| `export/` | Platform files that are not game resources (ignored by the import through `.gdignore`): `ios/icons/` with the generated iOS app icons, `android/icons/` with the generated Android launcher icons. |
| `tests/` | Headless test runner (extends `WhiteTestRunner`) and tests. |
| `addons/potion/` | Potion (submodule). |
| `build/` | Local output (exports, generated puzzle files, screenshots). Ignored by git. |

There is no `LICENSE` file: all rights reserved.

## Copied code

- `sim/board.gd`, `sim/solver.gd` and `sim/generator.gd` started as copies of White Tally's (design 5, ADR 0006). The
  first commit that adds them names the White Tally commit they were copied from. A bug fix in a copied part
  (canonical form, legal moves, reverse moves, solver search) is checked in White Tally too, and the other way round;
  the commit message says so.

## GDScript style

- Godot style guide: tabs, `snake_case` functions and variables, `PascalCase` classes and enums, `UPPER_CASE`
  constants. Lines within 120 characters.
- Static typing everywhere; kit interface methods keep the kit's `Variant` signatures.
- Internal members and functions start with `_` (kit hooks too).
- Global classes have the prefix `Sum` (`SumBoard`, `SumSolver`, `SumGenerator`, `SumGame`, `SumBoardView`,
  `SumStrings`). Kit classes have the prefix `White`; do not declare `White*` names here.
- `sim/` code must not use scenes, nodes, input, rendering, time or `user://`. It may use `JSON` and `FileAccess` on
  `res://`, and kit `core/` classes.
- Hot paths (move resolution, solver, generator) work on `PackedByteArray` states and integer move codes.
- Every rule change keeps `SumBoard.step()` and `SumBoard.step_reference()` in agreement.
- Documentation comments use `##`; ordinary comments `#`. Comments and identifiers in English.
- Player-facing texts live in `ui/strings.gd` (`SumStrings.TEXT`, Dutch and English), registered through the kit.
- Look-and-feel values (colours, sizes, timings) are set at the top of `ui/board_view.gd` (constants, or kit view
  members set in `_init()`).
- No credentials, keys or personal data in the repository.

## Coordinates and notation

- `x` to the right, `y` upwards, `(0, 0)` bottom-left, cell index `y * w + x` (as White Tally and the kit tile view).
- Cell names: upper-case column letter + row digit, `A1` bottom-left. Move tokens: direction + cell, `RC1`.
- Board text (`render()`, `board.rows`) lists the top row first; characters `.12345`.
- The board view converts to screen coordinates; nothing else uses screen orientation.

## Determinism

- The generator gives the same puzzle for the same seed on every machine: only `WhiteRng` (`range_int`, `shuffle`);
  never `RandomNumberGenerator`, `randi`, `randf`, `randomize` or `WhiteRng.next_float` in `sim/`.
- No floats in rules, solver or generator. Percent chances: `rng.range_int(0, 99) < percent`.
- Search limits are counts (expansions, candidates, retries, beam width), never time.
- Seeds: `WhiteSeed.practice("white-sum", i, level)` for the pool; trial seeds
  `WhiteSeed.fnv1a64("white-sum-trial|<n>|<level>")`; [later] `WhiteSeed.daily("white-sum", date, level)`.
- In phase 1 the pool may be rebuilt freely; from phase 2 published days are never regenerated.

## Tests

- Run headless; import first after a fresh clone or a new `class_name`:

```bash
godot --headless --path . --import
timeout 300 godot --headless --path . res://addons/potion/tests/run_kit_tests.tscn
timeout 300 godot --headless --path . res://tests/run_tests.tscn -- --min-checks=<N>
```

- `tests/run_tests.gd` extends `WhiteTestRunner`; CI's `MIN_CHECKS` equals the current check count; raise it when
  tests are added. `ci.yml` and `ios.yml` use the same number.
- `what` in `check(ok, what)` describes the expected behaviour in plain words.
- Rule tests build boards with `SumBoard.from_rows()` and compare with `render()`. Every example in design 2.7 is a
  test. The independent oracle in the tests shares no code with `SumBoard`.
- Every shipped puzzle in `data/` is re-checked by the tests (converts, stable, path clears the board in par moves,
  par in band). Full re-solving is done with `tools/verify_puzzles.gd`, not in CI.
- `tools/par_golden.gd -- --compare` re-solves every stored puzzle, plus derived cases with small caps and the
  fallbacks, and compares every result field and its type with `tests/fixtures/par_golden.json`, recorded once
  with `--write` on the reference solver (`--force` to replace it). Run it after any solver change; never rewrite
  the fixture to make it pass.
- UI is checked with the kit's debug screenshot mode and `tools/shots.txt`; screenshots are not committed.

## Puzzle data

- Measure the generator before and after changing it:

```bash
godot --headless --path . -s res://tools/measure.gd -- --seeds=50
```

- Phase 1: build the pool in parallel, merge, verify, then copy to `data/`:

```bash
for k in 0 1 2 3 4 5 6 7; do
  godot --headless --path . -s res://tools/build_puzzles.gd -- --practice=5 --start=$((k*5)) --out=build/practice_$k.json &
done; wait
for k in 0 1 2 3 4 5 6 7; do
  godot --headless --path . -s res://tools/build_puzzles.gd -- --merge=build/practice_$k.json --into=build/practice.json
done
godot --headless --path . -s res://tools/verify_puzzles.gd -- --file=build/practice.json
```

- [later] Daily puzzles: build ahead, verify, then `--merge` into `data/daily.json`; keep at least 14 days ahead.
- Run the tests and the verify tool before committing data.

## iOS builds

Design section 16, ADR 0007.

- iOS builds only come from `.github/workflows/ios.yml`: started by hand (Actions, "iOS", Run workflow) on `develop` or
  `main`, or by pushing a tag `v<config/version>`. Never from an ordinary push.
- The marketing version is `application/config/version` in `project.godot`; raise it by hand for a new version line.
  The build number is the workflow's run number; never edit it.
- `export_presets.cfg` keeps the team id and both iOS version fields empty; the workflow fills them on the runner.
- Signing material (`*.p12`, `*.p8`, `*.mobileprovision`, `*.cer`, `*.csr`, `*.key`) never enters the repository;
  it lives only in the GitHub environment `testflight` as base64 secrets. The README names the secrets, never values.
- After a change to `icon.svg`, regenerate the iOS icons and commit them:

```bash
godot --headless --path . -s res://tools/ios_icons.gd
```

- Distribution certificate and provisioning profile expire after one year; the workflow warns 30 days ahead. Renewal
  replaces the secrets `IOS_DIST_CERT_P12_BASE64`, `IOS_DIST_CERT_PASSWORD` and `IOS_PROFILE_BASE64`.

## Android builds

- Android builds (Google Play) come from the release tools in `ios-release` (`bin/android.sh white-sum`), not from
  this repository's CI. They use the preset `Android` (White Kit design 16.2): gradle build, unsigned AAB, package
  `nl.steefbeest.whitesum`, label `White Sum`.
- CI builds a debug test app from the same preset, rewritten on the runner only: `nl.steefbeest.whitesum.debug`, label
  `White Sum test` (White Kit design 16.4, plus clearing the target SDK override, which Godot refuses without gradle).
  It is the artifact `android-debug` and, on `develop`, `android.apk` next to the play version.
- `version/name` stays empty and `version/code` stays 1; the release tools fill both in their snapshot.
- The preset requests no permissions, as the game makes no network calls; `tests/android_tests.gd` checks both.
- After a change to `icon.svg`, regenerate the Android icons as well and commit them:

```bash
godot --headless --path . -s res://tools/android_icons.gd
```

## Git and CI

- `develop` is the working branch; every push to `develop` runs CI and (from phase 1b) publishes the play version at
  https://play.white-sum.steefbeest.nl. `main` is protected and updated through pull requests only.
- `.github/workflows/ci.yml` comes from the kit template (`addons/potion/templates/ci.yml`); `ios.yml` is the
  game's own.
- Branch names: `feature/<description>`, `fix/<description>`, `chore/<description>`.
- Commit messages in English, imperative, short subject line.
- CI must be green before merging to `main`. Do not commit build output.
