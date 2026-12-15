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

function cameraModality(status) {
  if (status && typeof status.camera_modality === "string"
      && status.camera_modality.trim().toLowerCase() === "ir") {
    return "ir"
  }
  return "rgb"
}

function isIrAvailable(status) {
  return !!(status && status.ir_available === true)
}

function isIrEnabled(status) {
  return !!(status && status.ir_enabled === true)
}

function isIrEmitterOff(status) {
  return !!(status && status.ir_emitter_off === true)
}

function hasModalityMismatch(status) {
  if (!isEnrolled(status)) return false
  if (!status || typeof status.template_modality !== "string") return false
  var tm = status.template_modality.trim().toLowerCase()
  if (tm !== "rgb" && tm !== "ir") return false
  return tm !== cameraModality(status)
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
  if (verdict.outcome === "spoof_denied"
      || verdict.outcome === "no_match"
      || verdict.outcome === "ir_emitter_off"
      || verdict.outcome === "modality_mismatch") {
    return "bad"
  }
  return "neutral"
}

function formatDurationMs(ms) {
  if (typeof ms !== "number" || !isFinite(ms) || ms < 0) return ""
  if (ms >= 1000) {
    return (ms / 1000.0).toFixed(1) + "s"
  }
  return Math.round(ms) + "ms"
}

function formatLatency(verdict) {
  if (!verdict || typeof verdict.latency_ms !== "number" || verdict.latency_ms <= 0) return ""
  return formatDurationMs(verdict.latency_ms)
}

function hasTimingBreakdown(verdict) {
  return !!(verdict
    && typeof verdict.camera_ms === "number" && isFinite(verdict.camera_ms) && verdict.camera_ms >= 0
    && typeof verdict.inference_ms === "number" && isFinite(verdict.inference_ms) && verdict.inference_ms > 0)
}

function formatCameraMs(verdict) {
  return hasTimingBreakdown(verdict) ? formatDurationMs(verdict.camera_ms) : ""
}

function formatInferenceMs(verdict) {
  return hasTimingBreakdown(verdict) ? formatDurationMs(verdict.inference_ms) : ""
}

function parseVerifyOutput(stdoutText, stderrText, exitCode) {
  var out = String(stdoutText || "").trim()
  var err = String(stderrText || "").trim()
  var m = out.match(/similarity=([0-9.\-]+)\s+pad_score=([0-9.\-]+)\s+frames=(\d+)\s+latency=(\d+)ms/)
  if (exitCode === 0 && m) {
    var camMatch = out.match(/camera=(\d+)ms/)
    var infMatch = out.match(/inference=(\d+)ms/)
    return {
      outcome: "unlocked",
      similarity: parseFloat(m[1]),
      pad_score: parseFloat(m[2]),
      latency_ms: parseInt(m[4], 10),
      camera_ms: camMatch ? parseInt(camMatch[1], 10) : null,
      inference_ms: infMatch ? parseInt(infMatch[1], 10) : null
    }
  }
  var em = err.match(/outcome=([a-z_]+)/) || out.match(/outcome=([a-z_]+)/)
  return {
    outcome: em ? em[1] : "failed",
    similarity: null,
    pad_score: null,
    latency_ms: 0,
    camera_ms: null,
    inference_ms: null
  }
}
