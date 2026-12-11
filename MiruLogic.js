// Pure formatting & sanitization helpers for io.github.blizl.miru.

function plainText(value, maxLen) {
  var limit = maxLen > 0 ? maxLen : 160
  var s = String(value === undefined || value === null ? "" : value)
  s = s.replace(/[\r\n\t]+/g, " ").replace(/[<>]/g, "").trim()
  if (s.length > limit) s = s.slice(0, limit - 1) + "…"
  return s
}

function isEnrolled(status) {
  return !!(status && Array.isArray(status.enrolled_users) && status.enrolled_users.length > 0)
}

function isPamWired(status) {
  if (!status || !status.pam) return true
  return status.pam.wired === true
}

function isAttentionRequired(status) {
  return !!(status && status.require_attention === true)
}

function stateKind(status, binaryMissing, scanning) {
  if (binaryMissing) return "missing"
  if (!status || !status.reachable) return "offline"
  if (scanning || status.state === "scanning") return "scanning"
  if (status.paused) return "paused"
  if (!isEnrolled(status) || !isPamWired(status)) return "notEnrolled"
  return "ready"
}

function verdictSeverity(verdict) {
  if (!verdict || !verdict.outcome) return "neutral"
  if (verdict.outcome === "unlocked") return "good"
  if (verdict.outcome === "spoof_denied" || verdict.outcome === "no_match") return "bad"
  return "neutral"
}

function formatLatency(verdict) {
  if (!verdict || typeof verdict.latency_ms !== "number" || verdict.latency_ms <= 0) return ""
  if (verdict.latency_ms >= 1000) {
    return (verdict.latency_ms / 1000.0).toFixed(1) + "s"
  }
  return Math.round(verdict.latency_ms) + "ms"
}

function parseVerifyOutput(stdoutText, stderrText, exitCode) {
  var out = String(stdoutText || "").trim()
  var err = String(stderrText || "").trim()
  var m = out.match(/similarity=([0-9.\-]+)\s+pad_score=([0-9.\-]+)\s+frames=(\d+)\s+latency=(\d+)ms/)
  if (exitCode === 0 && m) {
    return {
      outcome: "unlocked",
      similarity: parseFloat(m[1]),
      pad_score: parseFloat(m[2]),
      latency_ms: parseInt(m[4], 10)
    }
  }
  var em = (err || out).match(/outcome=([a-z_]+)/)
  return {
    outcome: em ? em[1] : "failed",
    similarity: null,
    pad_score: null,
    latency_ms: 0
  }
}
