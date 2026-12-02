# Contributing a game to Omarcade

Omarcade is a small game collection, not a game engine. A contribution is one self-contained directory under `games/` plus a registry entry, strings, and a model test. The host owns the window, keyboard routing, records, persistence, theme, and layout; your game owns only its rules and its picture.

Start from `games/template/`. It is deliberately tiny and is not registered, so it never appears in the picker.

## The contract

A game directory contains exactly these pieces:

```text
games/<game-id>/
  Model.js     deterministic rules, no QML and no wall-clock reads
  Board.qml    drawing only, fed by the model
  Game.qml     the standard lifecycle and one Core.GameSurface
```

`<game-id>` must match `^[a-z][a-z0-9-]{0,31}$` (for example `word-run`, `tiny-tower`).

### Model.js

Pure functions over a plain state object. Same input, same output: no `Math.random()`, no `Date.now()`, no DOM, no I/O. Use a seeded generator if you need randomness; the Snake and Pulse models include a small xorshift implementation you can copy.

Rules that move over time expose `tick(game, dt)` and clamp `dt` themselves so a suspended shell cannot fast-forward a run.

### Board.qml

A `Canvas` that renders `game`. It receives `accent` and `foreground` from `GameSurface` and must not define its own colors. Use `Qt.rgba(color.r, color.g, color.b, alpha)` for transparency.

### Game.qml

Copy the shape from the template. The host relies on this exact interface:

| Member | Purpose |
| --- | --- |
| `property bool active` | True only while this game is visible; all timers must be gated on it. |
| `property var board` | The current game's record board, supplied by the host. |
| `property bool storageUnavailable` | Show storage failures instead of a record message. |
| `property var game` | Your model state. |
| `function reset()` | Return to the ready state without recording anything. Called when the picker opens. |
| `function handleKey(event)` | Accept the keys you use, set `event.accepted = true`, and return `true`. Return `false` for keys you do not handle. |
| `signal recordsRequested()` | The user asked for records; forward `GameSurface.recordsRequested`. |
| `signal runFinished(int primary, int secondary)` | A completed run. Emit once per run and only when the primary score is above zero. |
| `function setRecordResult(result)` | The host tells you whether the run set `newHeightPr` / `newStreakPr`. |

Everything visual comes from `Core.GameSurface`: title, big score, secondary label, PR button, ready/game-over card, controls line, theme colors, typography, and spacing. Supply strings and numbers; do not rebuild that chrome.

Two records per game use the shared generic fields: `primary` (the number in the big score, stored as `heightPr`) and `secondary` (stored as `streakPr`). Pick the pair that makes a run readable — for example pulses and perfect streak, or fruit and snake length.

## Register the game

Add one object to `GAME_LIST` in `core/GameRegistry.js`:

```js
{
  id: "word-run",
  component: "games/word-run/Game.qml",
  titleKey: "menu.wordRun",
  descriptionKey: "menu.wordRunBody",
  primaryPrKey: "word-run.scorePr",
  secondaryPrKey: "word-run.streakPr",
  primaryRunKey: "word-run.rankScore",
  secondaryRunKey: "word-run.rankStreak"
}
```

Then add those keys to `i18n/en.json`. `primaryRunKey` and `secondaryRunKey` must be plural objects:

```json
"word-run.rankScore": { "one": "%1 word", "other": "%1 words" }
```

The picker, records view, PR button, and IPC `{"game":"word-run"}` selection all read this entry. There is no second registration point.

## Test

Add `tests/<game-id>.test.cjs`, load `Model.js` into a `node:vm` context, and test the rules directly. Cover at least:

- a fresh game starts in the expected ready state;
- the main action scores;
- the fail condition ends the run;
- timing is clamped;
- a completed run produces sensible primary and secondary values.

```sh
tests/run
```

That runs the Node test suite and `tests/validate_games.py`. Both must pass. `omarchy plugin validate .` should stay green as well.

## Guardrails

`tests/validate_games.py` fails a contribution that:

- lacks `Model.js`, `Board.qml`, `Game.qml`, or a matching test;
- omits any required lifecycle member or `Core.GameSurface`;
- defines raw hex colors or custom font properties in game QML;
- opens its own window or touches files, processes, or the network;
- starts a timer that is not gated on `root.active`.

These exist so a contributed game cannot drift away from the collection's look or escape the host. If you believe you need an exception, open an issue describing the game first; do not work around the check.

## Design fit

The collection is calm, quiet, and geometric. A good Omarcade game:

- is readable in one glance on a 410×650 card;
- uses the theme accent for the player and foreground tones for everything else;
- has runs of roughly 30–90 seconds;
- scores upward, so a longer run is always better;
- teaches itself in one short line, with no tutorial screen;
- pauses cleanly when the picker is shown.

Avoid external assets, sound, animation that cannot be paused, and any scoring that rewards waiting.

## Submitting

1. Keep the change to your game directory, its registry entry, its strings, and its test.
2. Run `tests/run` and `omarchy plugin validate .`.
3. Describe the rules, the two PRs, and the failure condition in the pull request.
4. Include a screenshot of your game inside the overlay if the visuals changed.

Small, self-contained pull requests are easiest to review. If you want to add several games, send them one at a time.
