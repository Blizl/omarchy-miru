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

  // Output caps and deadlines for helper subprocesses so a stalled or noisy
  // child can never wedge refreshes, leave actions stuck busy, or exhaust
  // omarchy-shell memory.
  readonly property int statusTimeoutMs: 5000
  readonly property int verifyTimeoutMs: 15000
  readonly property int attentionTimeoutMs: 5000
  readonly property int irTimeoutMs: 5000
  readonly property int pauseTimeoutMs: 5000
  readonly property int polkitExpectTimeoutMs: 3000

  readonly property int maxStatusChars: 16384
  readonly property int maxVerifyChars: 8192
  readonly property int maxAttentionChars: 4096
  readonly property int maxIrChars: 4096
  readonly property int maxControlChars: 4096

  property var status: ({ reachable: false, enrolled_users: [] })
  property bool binaryMissing: false
  property bool scanning: false
  property bool actionBusy: false
  property bool attentionBusy: false
  property bool irBusy: false
  property var liveVerdict: null
  property string actionError: ""

  property var activeStatusRun: null
  property var activeVerifyRun: null
  property var activeAttentionRun: null
  property var activeIrRun: null
  property var activePauseRun: null
  property var activePolkitExpectRun: null

  readonly property var activeVerdict: liveVerdict !== null
    ? liveVerdict
    : (status && status.last_verdict ? status.last_verdict : null)

  function stopRun(run) {
    if (!run) return
    run.cancel()
  }

  function createBoundedRun(command, timeoutMs, maxChars, onFinished) {
    return boundedRunComponent.createObject(backend, {
      command: command,
      timeoutMs: timeoutMs,
      maxChars: maxChars,
      onFinishedCallback: onFinished
    })
  }

  function refresh() {
    if (activeStatusRun) return
    var run = null
    run = createBoundedRun(
      ["/usr/bin/miru", "status", "--json"],
      statusTimeoutMs,
      maxStatusChars,
      function(exitCode, stdoutText, stderrText, failReason) {
        if (backend.activeStatusRun === run) backend.activeStatusRun = null
        if (failReason !== "") {
          backend.status = { reachable: false, enrolled_users: [] }
          return
        }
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
          var parsed = JSON.parse(stdoutText)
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
    )
    activeStatusRun = run
    run.start()
  }

  function testScan() {
    if (actionBusy || activeVerifyRun || currentUser === "") return
    actionBusy = true
    scanning = true
    actionError = ""
    var run = null
    run = createBoundedRun(
      ["/usr/bin/miru", "verify", "--user", backend.currentUser],
      verifyTimeoutMs,
      maxVerifyChars,
      function(exitCode, stdoutText, stderrText, failReason) {
        if (backend.activeVerifyRun === run) backend.activeVerifyRun = null
        backend.actionBusy = false
        backend.scanning = false
        if (failReason === "timeout") {
          backend.actionError = "Verification timed out"
          backend.liveVerdict = {
            outcome: "failed",
            similarity: null,
            pad_score: null,
            latency_ms: 0,
            camera_ms: null,
            inference_ms: null
          }
          backend.refresh()
          return
        }
        if (failReason === "overflow") {
          backend.actionError = "Verification output exceeded limit"
          backend.liveVerdict = {
            outcome: "failed",
            similarity: null,
            pad_score: null,
            latency_ms: 0,
            camera_ms: null,
            inference_ms: null
          }
          backend.refresh()
          return
        }
        backend.liveVerdict = MiruLogic.parseVerifyOutput(stdoutText, stderrText, exitCode)
        backend.refresh()
      }
    )
    activeVerifyRun = run
    run.start()
  }

  function launchEnroll() {
    if (enrollProc.running || currentUser === "") return
    actionError = ""
    enrollProc.running = true
  }

  function setPaused(paused) {
    if (activePauseRun || currentUser === "") return
    actionError = ""
    var run = null
    run = createBoundedRun(
      ["/usr/bin/miru", paused ? "pause" : "resume", "--user", backend.currentUser],
      pauseTimeoutMs,
      maxControlChars,
      function(exitCode, stdoutText, stderrText, failReason) {
        if (backend.activePauseRun === run) backend.activePauseRun = null
        if (failReason === "timeout") {
          backend.actionError = "Pause toggle timed out"
        } else if (failReason === "overflow") {
          backend.actionError = "Pause toggle output exceeded limit"
        }
        backend.refresh()
      }
    )
    activePauseRun = run
    run.start()
  }

  function setRequireAttention(enabled) {
    if (attentionBusy || activeAttentionRun || actionBusy || currentUser === "") return
    actionError = ""
    attentionBusy = true
    var run = null
    run = createBoundedRun(
      ["/usr/bin/miru", "attention", enabled ? "on" : "off", "--user", backend.currentUser],
      attentionTimeoutMs,
      maxAttentionChars,
      function(exitCode, stdoutText, stderrText, failReason) {
        if (backend.activeAttentionRun === run) backend.activeAttentionRun = null
        backend.attentionBusy = false
        if (failReason === "timeout") {
          backend.actionError = "Attention toggle timed out"
        } else if (failReason === "overflow") {
          backend.actionError = "Attention toggle output exceeded limit"
        } else if (exitCode !== 0) {
          var msg = MiruLogic.plainText(stderrText || stdoutText, 120)
          backend.actionError = msg !== "" ? msg : ("Attention toggle failed (exit " + exitCode + ")")
        } else {
          backend.actionError = ""
        }
        backend.refresh()
      }
    )
    activeAttentionRun = run
    run.start()
  }

  function setIrEnabled(enabled) {
    if (irBusy || activeIrRun || actionBusy || currentUser === "") return
    actionError = ""
    irBusy = true
    var run = null
    run = createBoundedRun(
      ["/usr/bin/miru", "ir", enabled ? "on" : "off", "--user", backend.currentUser],
      irTimeoutMs,
      maxIrChars,
      function(exitCode, stdoutText, stderrText, failReason) {
        if (backend.activeIrRun === run) backend.activeIrRun = null
        backend.irBusy = false
        if (failReason === "timeout") {
          backend.actionError = "IR camera toggle timed out"
        } else if (failReason === "overflow") {
          backend.actionError = "IR camera toggle output exceeded limit"
        } else if (exitCode !== 0) {
          var msg = MiruLogic.plainText(stderrText || stdoutText, 120)
          backend.actionError = msg !== "" ? msg : ("IR camera toggle failed (exit " + exitCode + ")")
        } else {
          backend.actionError = ""
        }
        backend.refresh()
      }
    )
    activeIrRun = run
    run.start()
  }

  function wireLockScreen() {
    if (wireProc.running || activePolkitExpectRun || actionBusy) return
    actionError = ""
    actionBusy = true
    var run = null
    run = createBoundedRun(
      [
        "omarchy-shell", "-q", "omarchy.polkit", "expect",
        "/usr/bin/miru setup-pam",
        "Wire Miru face unlock into lock-screen PAM"
      ],
      polkitExpectTimeoutMs,
      maxControlChars,
      function() {
        if (backend.activePolkitExpectRun === run) backend.activePolkitExpectRun = null
        wireProc.running = true
      }
    )
    activePolkitExpectRun = run
    run.start()
  }

  Component.onCompleted: refresh()

  Component.onDestruction: {
    stopRun(activeStatusRun)
    stopRun(activeVerifyRun)
    stopRun(activeAttentionRun)
    stopRun(activeIrRun)
    stopRun(activePauseRun)
    stopRun(activePolkitExpectRun)
    activeStatusRun = null
    activeVerifyRun = null
    activeAttentionRun = null
    activeIrRun = null
    activePauseRun = null
    activePolkitExpectRun = null
    if (wireProc.running) wireProc.running = false
  }

  Timer {
    interval: backend.pollIntervalMs
    running: true
    repeat: true
    onTriggered: backend.refresh()
  }

  Component {
    id: boundedRunComponent

    QtObject {
      id: run

      property var command: []
      property int timeoutMs: 5000
      property int maxChars: 16384
      property var onFinishedCallback: null

      property string stdoutBuf: ""
      property string stderrBuf: ""
      property int totalChars: 0
      property bool settled: false

      function start() {
        proc.command = run.command
        proc.running = true
        deadlineTimer.restart()
      }

      function cancel() {
        if (settled) return
        settled = true
        deadlineTimer.stop()
        stdoutBuf = ""
        stderrBuf = ""
        if (proc.running) {
          proc.signal(9)
          proc.running = false
        }
        run.destroy()
      }

      function finish(exitCode, failReason) {
        if (settled) return
        settled = true
        deadlineTimer.stop()
        var out = failReason === "" ? stdoutBuf : ""
        var err = failReason === "" ? stderrBuf : ""
        stdoutBuf = ""
        stderrBuf = ""
        if (failReason !== "" && proc.running) {
          proc.signal(9)
          proc.running = false
        }
        var cb = onFinishedCallback
        onFinishedCallback = null
        if (typeof cb === "function") {
          cb(exitCode, out, err, failReason)
        }
        run.destroy()
      }

      function appendChunk(isStderr, chunk) {
        if (settled) return
        var s = String(chunk === undefined || chunk === null ? "" : chunk)
        if (s.length === 0) return
        totalChars += s.length
        if (totalChars > maxChars) {
          finish(-1, "overflow")
          return
        }
        if (isStderr) {
          stderrBuf += s
        } else {
          stdoutBuf += s
        }
      }

      property Timer deadlineTimer: Timer {
        interval: run.timeoutMs
        repeat: false
        onTriggered: run.finish(-1, "timeout")
      }

      property Process proc: Process {
        stdout: SplitParser {
          splitMarker: ""
          onRead: function(chunk) { run.appendChunk(false, chunk) }
        }
        stderr: SplitParser {
          splitMarker: ""
          onRead: function(chunk) { run.appendChunk(true, chunk) }
        }
        onExited: function(exitCode) {
          run.finish(exitCode, "")
        }
      }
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
    id: wireProc
    command: ["pkexec", "/usr/bin/miru", "setup-pam"]
    onExited: function() {
      backend.actionBusy = false
      backend.refresh()
    }
  }
}
