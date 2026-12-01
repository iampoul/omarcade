# Omastack

A small, calm stacking game for the Omarchy shell. Take a one-minute break, drop a few slabs, and beat your local personal records.

## Play

Click the stacked-squares icon in the bar, or summon the overlay directly:

```sh
omarchy-shell shell summon io.github.iampoul.omastack
```

- **Space**, **Enter**, or **click**: start, drop a slab, or restart after a run.
- **R**: open or close the local records.
- **Esc**: close the game.

Only the overlapping part of a slab survives. Drops within a small center tolerance are perfect: they keep the full slab and extend your perfect streak. The game gradually gets faster, and a complete miss ends the run.

The records view keeps your all-time height PR, perfect-streak PR, and ten best completed runs. There is no network access, account, or background service.

## Install

From a committed checkout:

```sh
omarchy plugin add "file://$PWD" --enable
omarchy restart shell
```

Add `io.github.iampoul.omastack` to the desired bar section if Omarchy does not place it automatically.

## Local data

Scores are stored at `${XDG_STATE_HOME:-~/.local/state}/omarchy/omastack-scores.json`. Writes are atomic. If an existing score file cannot be parsed, Omastack leaves it untouched and disables record saving rather than replacing it.

Delete that file to reset all local records. Closing an unfinished run does not record it; zero-height runs are ignored too.

## Develop

```sh
tests/run                 # Pure game and scoreboard tests
omarchy plugin validate . # Manifest and plugin validation
```

`Model.js` contains the game rules and scoreboard logic without QML dependencies. `GameCanvas.qml` only renders and animates the current model. The game timer runs only while the overlay is visible and active or a short drop animation is finishing.

For live development, copy changed files into `~/.config/omarchy/plugins/io.github.iampoul.omastack/` and run `omarchy restart shell`.

## License

MIT
