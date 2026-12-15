import test from "node:test"
import assert from "node:assert/strict"
import fs from "node:fs"
import path from "node:path"
import vm from "node:vm"
import { fileURLToPath } from "node:url"

const __dirname = path.dirname(fileURLToPath(import.meta.url))
const repoRoot = path.resolve(__dirname, "..")

function loadMiruLogic() {
  const source = fs.readFileSync(path.join(repoRoot, "MiruLogic.js"), "utf8")
  const context = {}
  vm.createContext(context)
  vm.runInContext(source, context, { filename: "MiruLogic.js" })
  return context
}

const MiruLogic = loadMiruLogic()

test("legacy status JSON without IR fields defaults cleanly to RGB and IR disabled", () => {
  const legacyStatus = {
    reachable: true,
    state: "idle",
    paused: false,
    enrolled_users: ["vliang"],
    pam: { wired: true, service: "omarchy-lock-password" },
    require_attention: true,
    attention_model_loaded: true,
    last_verdict: null
  }

  assert.equal(MiruLogic.cameraModality(legacyStatus), "rgb")
  assert.equal(MiruLogic.isIrAvailable(legacyStatus), false)
  assert.equal(MiruLogic.isIrEnabled(legacyStatus), false)
  assert.equal(MiruLogic.isIrEmitterOff(legacyStatus), false)
  assert.equal(MiruLogic.hasModalityMismatch(legacyStatus), false)
  assert.equal(MiruLogic.stateKind(legacyStatus, false, false), "ready")
})

test("null, undefined, and malformed status values return safe defaults", () => {
  for (const bad of [null, undefined, {}, { camera_modality: 42, ir_available: "true", ir_enabled: 1, ir_emitter_off: "yes" }]) {
    assert.equal(MiruLogic.cameraModality(bad), "rgb")
    assert.equal(MiruLogic.isIrAvailable(bad), false)
    assert.equal(MiruLogic.isIrEnabled(bad), false)
    assert.equal(MiruLogic.isIrEmitterOff(bad), false)
    assert.equal(MiruLogic.hasModalityMismatch(bad), false)
  }

  assert.equal(MiruLogic.cameraModality({ camera_modality: "<img src=x>" }), "rgb")
  assert.equal(MiruLogic.cameraModality({ camera_modality: " IR " }), "ir")
})

test("IR active status is detected cleanly without modality mismatch", () => {
  const irActive = {
    reachable: true,
    enrolled_users: ["vliang"],
    camera_modality: "ir",
    configured_modality: "ir",
    ir_available: true,
    ir_enabled: true,
    ir_experimental: true,
    ir_emitter_off: false,
    template_modality: "ir"
  }

  assert.equal(MiruLogic.cameraModality(irActive), "ir")
  assert.equal(MiruLogic.isIrAvailable(irActive), true)
  assert.equal(MiruLogic.isIrEnabled(irActive), true)
  assert.equal(MiruLogic.isIrEmitterOff(irActive), false)
  assert.equal(MiruLogic.hasModalityMismatch(irActive), false)
})

test("IR available but disabled reports RGB active and ir_available=true", () => {
  const irOff = {
    reachable: true,
    enrolled_users: ["vliang"],
    camera_modality: "rgb",
    configured_modality: "rgb",
    ir_available: true,
    ir_enabled: false,
    ir_experimental: true,
    ir_emitter_off: false,
    template_modality: "rgb"
  }

  assert.equal(MiruLogic.cameraModality(irOff), "rgb")
  assert.equal(MiruLogic.isIrAvailable(irOff), true)
  assert.equal(MiruLogic.isIrEnabled(irOff), false)
  assert.equal(MiruLogic.isIrEmitterOff(irOff), false)
  assert.equal(MiruLogic.hasModalityMismatch(irOff), false)
})

test("IR emitter off fallback reports emitter off and detects mismatch against IR template", () => {
  const emitterOff = {
    reachable: true,
    enrolled_users: ["vliang"],
    camera_modality: "rgb",
    configured_modality: "ir",
    ir_available: true,
    ir_enabled: true,
    ir_experimental: true,
    ir_emitter_off: true,
    template_modality: "ir"
  }

  assert.equal(MiruLogic.cameraModality(emitterOff), "rgb")
  assert.equal(MiruLogic.isIrAvailable(emitterOff), true)
  assert.equal(MiruLogic.isIrEnabled(emitterOff), true)
  assert.equal(MiruLogic.isIrEmitterOff(emitterOff), true)
  assert.equal(MiruLogic.hasModalityMismatch(emitterOff), true)
})

test("hasModalityMismatch handles enrolled, unenrolled, null, and switched modes", () => {
  // Enrolled RGB template while camera switched to IR
  assert.equal(MiruLogic.hasModalityMismatch({
    enrolled_users: ["vliang"],
    camera_modality: "ir",
    template_modality: "rgb"
  }), true)

  // Enrolled IR template while camera switched to RGB
  assert.equal(MiruLogic.hasModalityMismatch({
    enrolled_users: ["vliang"],
    camera_modality: "rgb",
    template_modality: "ir"
  }), true)

  // Enrolled IR template when camera_modality omitted (defaults to RGB)
  assert.equal(MiruLogic.hasModalityMismatch({
    enrolled_users: ["vliang"],
    template_modality: "ir"
  }), true)

  // Not enrolled: never reports mismatch
  assert.equal(MiruLogic.hasModalityMismatch({
    enrolled_users: [],
    camera_modality: "ir",
    template_modality: "rgb"
  }), false)

  // Null / unknown / missing template_modality: no mismatch
  assert.equal(MiruLogic.hasModalityMismatch({
    enrolled_users: ["vliang"],
    camera_modality: "ir",
    template_modality: null
  }), false)

  assert.equal(MiruLogic.hasModalityMismatch({
    enrolled_users: ["vliang"],
    camera_modality: "ir",
    template_modality: "depth"
  }), false)
})

test("verdictSeverity classifies IR and modality mismatch outcomes as bad", () => {
  assert.equal(MiruLogic.verdictSeverity({ outcome: "unlocked" }), "good")
  assert.equal(MiruLogic.verdictSeverity({ outcome: "spoof_denied" }), "bad")
  assert.equal(MiruLogic.verdictSeverity({ outcome: "no_match" }), "bad")
  assert.equal(MiruLogic.verdictSeverity({ outcome: "ir_emitter_off" }), "bad")
  assert.equal(MiruLogic.verdictSeverity({ outcome: "modality_mismatch" }), "bad")
  assert.equal(MiruLogic.verdictSeverity({ outcome: "no_attention" }), "neutral")
  assert.equal(MiruLogic.verdictSeverity({ outcome: "failed" }), "neutral")
  assert.equal(MiruLogic.verdictSeverity(null), "neutral")
})

test("parseVerifyOutput parses ir_emitter_off, modality_mismatch, and unlocked outputs", () => {
  const emitter = MiruLogic.parseVerifyOutput("", "error: outcome=ir_emitter_off", 1)
  assert.equal(emitter.outcome, "ir_emitter_off")

  const mismatch = MiruLogic.parseVerifyOutput(
    "outcome=modality_mismatch",
    "note: sensor changed since enrollment",
    1
  )
  assert.equal(mismatch.outcome, "modality_mismatch")

  const ok = MiruLogic.parseVerifyOutput(
    "similarity=0.81 pad_score=3.12 frames=2 latency=420ms camera=180ms inference=240ms",
    "",
    0
  )
  assert.equal(ok.outcome, "unlocked")
  assert.equal(ok.latency_ms, 420)
  assert.equal(ok.camera_ms, 180)
  assert.equal(ok.inference_ms, 240)
})

test("plainText neutralizes markup-shaped input for tooltip and error sinks", () => {
  const hostile = '<img src="https://example.invalid/tracker">\nHello\t<b>World</b>'
  const clean = MiruLogic.plainText(hostile, 64)
  assert.equal(clean.includes("<"), false)
  assert.equal(clean.includes(">"), false)
  assert.equal(clean.includes("\n"), false)
  assert.equal(clean.includes("\t"), false)
})

test("i18n/en.json includes all IR keys with plain, Experimental-labeled copy", () => {
  const en = JSON.parse(fs.readFileSync(path.join(repoRoot, "i18n", "en.json"), "utf8"))
  assert.equal(en["panel.row.camera"], "Camera")
  assert.match(en["panel.camera.ir"], /Experimental/)
  assert.match(en["panel.camera.irShort"], /Exp\./)
  assert.match(en["panel.row.ir"], /Experimental/)
  assert.ok(en["panel.row.irEnabledHint"])
  assert.ok(en["panel.row.irDisabledHint"])
  assert.ok(en["panel.row.irUnavailable"])
  assert.ok(en["panel.row.irEmitterOff"])
  assert.ok(en["panel.modalityMismatchHint"].includes("%1"))
  assert.ok(en["panel.tooltip.reachable"].includes("%1"))
  assert.ok(en["panel.tooltip.reachable"].includes("%2"))
  assert.ok(en["panel.verdict.irEmitterOff"])
  assert.ok(en["panel.verdict.modalityMismatch"])
})
