import QtQuick
import Quickshell
import Quickshell.Io
import "Model.js" as Model

Item {
  id: root

  readonly property string stateHome: Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")
  readonly property string scorePath: stateHome + "/omarchy/omastack-scores.json"
  property var board: Model.emptyScores()
  property bool ready: false
  property bool unreadable: false

  function load(raw) {
    try {
      root.board = Model.decodeScores(raw)
      root.ready = true
      root.unreadable = false
    } catch (error) {
      // Never overwrite an existing file we could not understand.
      root.board = Model.emptyScores()
      root.ready = false
      root.unreadable = true
      console.warn("omastack: refusing to overwrite invalid score file:", String(error))
    }
  }

  function record(height, bestStreak) {
    if (!root.ready || root.unreadable)
      return { recorded: false, newHeightPr: false, newStreakPr: false, storageFailed: true }

    try {
      var result = Model.recordRun(root.board, height, bestStreak, new Date().toISOString())
      if (!result.recorded) return result
      scoreFile.setText(JSON.stringify(result.board, null, 2) + "\n")
      root.board = result.board
      return result
    } catch (error) {
      console.warn("omastack: could not record run:", String(error))
      return { recorded: false, newHeightPr: false, newStreakPr: false, storageFailed: true }
    }
  }

  FileView {
    id: scoreFile
    path: root.scorePath
    watchChanges: true
    atomicWrites: true
    printErrors: false
    onLoaded: root.load(text())
    onLoadFailed: {
      // A missing state file is the normal first-run case and FileView creates it on save.
      root.board = Model.emptyScores()
      root.ready = true
      root.unreadable = false
    }
    onFileChanged: reload()
  }
}
