# Omarcade

![Omarcade game picker](screenshot.png)

Small, calm games for the Omarchy shell. Take a one-minute break and beat your local personal records.

Omarcade ships with three games:

- **Stack** — drop slabs, keep what overlaps, chase a perfect streak.
- **Snake** — eat fruit, grow long, avoid walls and yourself.
- **Pulse** — stop an expanding ring inside the target band.

Each game has independent all-time PRs and a top-ten list of completed runs. There is no network access, account, or background service.

## Play

Click the game icon in the bar, or summon the overlay:

```sh
omarchy-shell shell summon io.github.iampoul.omarcade
```

The picker opens at the game list. Use arrows and **Enter**, or click a game. **Esc** steps back to the picker; Esc on the picker closes the overlay. Opening never starts a run.

Every game shares the same gestures:

- **Space**, **Enter**, or **click**: start, act, or retry after a run.
- **R**: open or close that game's records.
- **Esc**: return to the picker.

Game-specific controls are listed here and on screen:

| Game | Action | PRs |
| --- | --- | --- |
| Stack | Space drops a slab. Centered drops are perfect. | Height, perfect streak |
| Snake | Arrows or WASD steer; direct reversals are rejected. | Fruit, longest snake |
| Pulse | Space stops the ring. Tight stops build a streak. | Pulses, perfect streak |

Stepping back to the picker pauses an unfinished run rather than recording it.

## IPC and break hooks

Other programs can control the overlay through `omarchy-shell`; no QML integration or synthetic keyboard input is needed:

```sh
# Open at the game picker
omarchy-shell shell summon io.github.iampoul.omarcade

# Open a specific game directly
omarchy-shell shell summon io.github.iampoul.omarcade '{"game":"snake"}'

# Toggle the overlay, useful for keybindings
omarchy-shell shell toggle io.github.iampoul.omarcade

# Close it when an automated break is over
omarchy-shell shell hide io.github.iampoul.omarcade
```

The optional payload is a small JSON object. `game` may be any registered id: `stack`, `snake`, or `pulse`. Unknown ids are ignored and the picker opens instead.

For example, offer a break while a long build runs, then close the game on either success or failure:

```sh
omarchy-shell shell summon io.github.iampoul.omarcade
trap 'omarchy-shell shell hide io.github.iampoul.omarcade' EXIT
make -j
```

The same commands can be called from agent hooks, loaders, launchers, or language-specific IPC wrappers. Opening never starts a run automatically: the user still chooses when to press Space or click. Omit the `hide` call when the break should stay open after the task finishes.

## Install

From the public repository:

```sh
omarchy plugin add "https://github.com/iampoul/omarcade.git" --enable
omarchy restart shell
```

For local development, install the checkout directly:

```sh
omarchy plugin add "file://$PWD" --enable
omarchy restart shell
```

Add `io.github.iampoul.omarcade` to the desired bar section if Omarchy does not place it automatically.

## Local data

Scores are stored at `${XDG_STATE_HOME:-~/.local/state}/omarchy/omarcade-scores.json`. The version 2 store keeps one board per game; adding a game does not disturb existing records, and version 1 Stack files migrate automatically without losing runs or PRs. Writes are atomic. If an existing score file cannot be parsed, Omarcade leaves it untouched and disables record saving rather than replacing it.

Delete that file to reset all local records. Closing an unfinished run does not record it; zero-score runs are ignored too.

## Remove

```sh
omarchy plugin remove io.github.iampoul.omarcade --yes
omarchy restart shell
```

Removing the plugin leaves your local scores untouched. Delete the score file above as well if you want to clear them.

## Add a game

The collection is built to accept new games without touching the host. See [CONTRIBUTE.md](CONTRIBUTE.md) and start from `games/template/`.

In short:

1. Copy `games/template/` to `games/<your-game-id>/`.
2. Write deterministic rules in `Model.js` and rendering in `Board.qml`.
3. Keep the shared `GameSurface` shell in `Game.qml`.
4. Add your ids and strings in `core/GameRegistry.js` and `i18n/en.json`.
5. Add `tests/<your-game-id>.test.cjs` and run `tests/run`.

```sh
tests/run                 # model, registry, template, and guardrail checks
omarchy plugin validate . # manifest and plugin validation
```

The repository layout:

```text
core/          shared host: registry, game chrome, picker card, records, score store
games/stack/   one self-contained game: Model.js, Board.qml, Game.qml
games/snake/
games/pulse/
games/template/ unregistered starting point for contributions
GameHost.qml   picker, keyboard routing, record saving, overlay window
```

`tests/validate_games.py` enforces the contribution contract: every game registers its metadata, uses `GameSurface` for all visual tokens, exposes the standard lifecycle, gates timers on `active`, has a model test, and contains no window, file, process, or network code.

For live development, copy changed files into `~/.config/omarchy/plugins/io.github.iampoul.omarcade/` and run `omarchy restart shell`.

## License

MIT
