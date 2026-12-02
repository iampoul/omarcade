# Game template

Copy this directory to `games/<your-game-id>/`, then follow `../../CONTRIBUTE.md`.

The example is intentionally tiny: Space/click increments a score and completes a run at ten. Replace `Model.js` with deterministic game rules, `Board.qml` with rendering, and the `template.*` strings with your own catalog entries. Keep the public lifecycle and `Core.GameSurface` in `Game.qml` intact.

This directory is not registered, so it does not appear in the picker.
