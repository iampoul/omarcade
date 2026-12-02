import QtQuick
import Quickshell
import Quickshell.Io
import "ScoreModel.js" as Model

Item {
  id: root

  readonly property string stateHome: Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")
  readonly property string scorePath: stateHome + "/omarchy/omarcade-scores.json"
  property var store: Model.emptyStore()
  property bool ready: false
  property bool unreadable: false
  property bool saveFailed: false

  function boardFor(game) {
    return root.store[game] || Model.emptyScores()
  }

  function load(raw) {
    try {
      root.store = Model.decodeStore(raw)
      root.ready = true
      root.unreadable = false
      root.saveFailed = false
    } catch (error) {
      // Never overwrite an existing file we could not understand.
      root.store = Model.emptyStore()
      root.ready = false
      root.unreadable = true
      console.warn("omarcade: refusing to overwrite invalid score file:", String(error))
    }
  }

  function record(game, height, secondary) {
    if (!root.ready || root.unreadable)
      return { recorded: false, newHeightPr: false, newStreakPr: false, storageFailed: true }

    try {
      var result = Model.recordStoreRun(root.store, game, height, secondary, new Date().toISOString())
      if (!result.recorded) return result
      root.saveFailed = false
      scoreFile.setText(JSON.stringify(result.store, null, 2) + "\n")
      root.store = result.store
      return result
    } catch (error) {
      console.warn("omarcade: could not record run:", String(error))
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
    onLoadFailed: function(error) {
      if (error === FileViewError.FileNotFound) {
        // A missing state file is normal; FileView creates it and its directory on save.
        root.store = Model.emptyStore()
        root.ready = true
        root.unreadable = false
        root.saveFailed = false
      } else {
        root.ready = false
        root.unreadable = true
        console.warn("omarcade: score load failed:", FileViewError.toString(error))
      }
    }
    onSaved: root.saveFailed = false
    onSaveFailed: function(error) {
      root.saveFailed = true
      console.warn("omarcade: score save failed:", FileViewError.toString(error))
    }
    onFileChanged: reload()
  }
}
