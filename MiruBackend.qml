import QtQuick
import Quickshell
import Quickshell.Io
import "MiruLogic.js" as MiruLogic

Item {
  id: backend

  property var settings: ({})
  property bool panelOpen: false

  readonly property string currentUser: Quickshell.env("USER") || Quickshell.env("LOGNAME") || ""
  readonly property int pollIntervalMs: {
    var sec = settings && settings.refreshIntervalSec !== undefined
      ? Number(settings.refreshIntervalSec)
      : 30
    if (!isFinite(sec) || sec < 5) sec = 30
    return Math.min(600, Math.max(5, sec)) * 1000
  }

  property var status: ({ reachable: false, enrolled_users: [] })
  property bool binaryMissing: false
  property bool scanning: false
  property bool actionBusy: false
  readonly property bool attentionBusy: attentionProc.running
  property var liveVerdict: null
  property string actionError: ""

  readonly property var activeVerdict: liveVerdict !== null
    ? liveVerdict
    : (status && status.last_verdict ? status.last_verdict : null)

  function refresh() {
    if (statusProc.running) return
    statusProc.stdoutText = ""
    statusProc.stderrText = ""
    statusProc.running = true
  }

  function testScan() {
    if (actionBusy || verifyProc.running || currentUser === "") return
    actionBusy = true
    scanning = true
    actionError = ""
    verifyProc.stdoutText = ""
    verifyProc.stderrText = ""
    verifyProc.running = true
  }

  function launchEnroll() {
    if (enrollProc.running || currentUser === "") return
    actionError = ""
    enrollProc.running = true
  }

  function setPaused(paused) {
    if (pauseProc.running || currentUser === "") return
    actionError = ""
    pauseProc.targetPaused = !!paused
    pauseProc.running = true
  }

  function setRequireAttention(enabled) {
    if (attentionProc.running || actionBusy || currentUser === "") return
    actionError = ""
    attentionProc.targetEnabled = !!enabled
    attentionProc.stdoutText = ""
    attentionProc.stderrText = ""
    attentionProc.running = true
  }

  function wireLockScreen() {
    if (wireProc.running || actionBusy) return
    actionError = ""
    actionBusy = true
    polkitExpectProc.running = true
  }

  Component.onCompleted: refresh()

  Timer {
    interval: backend.pollIntervalMs
    running: true
    repeat: true
    onTriggered: backend.refresh()
  }

  Process {
    id: statusProc
    property string stdoutText: ""
    property string stderrText: ""
    command: ["/usr/bin/miru", "status", "--json"]
    stdout: StdioCollector {
      onStreamFinished: statusProc.stdoutText = text
    }
    stderr: StdioCollector {
      onStreamFinished: statusProc.stderrText = text
    }
    onExited: function(exitCode) {
      if (exitCode === 127) {
        backend.binaryMissing = true
        backend.status = { reachable: false, enrolled_users: [] }
        return
      }
      backend.binaryMissing = false
      if (exitCode !== 0) {
        backend.status = { reachable: false, enrolled_users: [] }
        return
      }
      try {
        var parsed = JSON.parse(statusProc.stdoutText)
        if (parsed && typeof parsed === "object") {
          parsed.reachable = true
          backend.status = parsed
          if (parsed.last_verdict) {
            backend.liveVerdict = null
          }
          return
        }
      } catch (e) {}
      backend.status = { reachable: false, enrolled_users: [] }
    }
  }

  Process {
    id: verifyProc
    property string stdoutText: ""
    property string stderrText: ""
    command: ["/usr/bin/miru", "verify", "--user", backend.currentUser]
    stdout: StdioCollector {
      onStreamFinished: verifyProc.stdoutText = text
    }
    stderr: StdioCollector {
      onStreamFinished: verifyProc.stderrText = text
    }
    onExited: function(exitCode) {
      backend.actionBusy = false
      backend.scanning = false
      backend.liveVerdict = MiruLogic.parseVerifyOutput(verifyProc.stdoutText, verifyProc.stderrText, exitCode)
      backend.refresh()
    }
  }

  Process {
    id: enrollProc
    command: ["/usr/bin/miru-enroll", "--user", backend.currentUser]
    onExited: function() {
      backend.refresh()
    }
  }

  Process {
    id: pauseProc
    property bool targetPaused: false
    command: ["/usr/bin/miru", targetPaused ? "pause" : "resume", "--user", backend.currentUser]
    onExited: function() {
      backend.refresh()
    }
  }

  Process {
    id: attentionProc
    property bool targetEnabled: true
    property string stdoutText: ""
    property string stderrText: ""
    command: ["/usr/bin/miru", "attention", targetEnabled ? "on" : "off", "--user", backend.currentUser]
    stdout: StdioCollector {
      onStreamFinished: attentionProc.stdoutText = text
    }
    stderr: StdioCollector {
      onStreamFinished: attentionProc.stderrText = text
    }
    onExited: function(exitCode) {
      if (exitCode !== 0) {
        var msg = MiruLogic.plainText(attentionProc.stderrText || attentionProc.stdoutText, 120)
        backend.actionError = msg !== "" ? msg : ("Attention toggle failed (exit " + exitCode + ")")
      } else {
        backend.actionError = ""
      }
      backend.refresh()
    }
  }

  Process {
    id: polkitExpectProc
    command: [
      "omarchy-shell", "-q", "omarchy.polkit", "expect",
      "/usr/bin/miru setup-pam",
      "Wire Miru face unlock into lock-screen PAM"
    ]
    onExited: function() {
      wireProc.running = true
    }
  }

  Process {
    id: wireProc
    command: ["pkexec", "/usr/bin/miru", "setup-pam"]
    onExited: function() {
      backend.actionBusy = false
      backend.refresh()
    }
  }
}
