pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui as Ui
import "MiruLogic.js" as MiruLogic

// Native Omarchy bar icon & minimalist control card for Miru (mirud).
Ui.Panel {
  id: root
  moduleName: "io.github.blizl.miru"
  ipcTarget: "io.github.blizl.miru"
  manageIpc: false

  readonly property color fg: (bar && bar.foreground !== undefined) ? bar.foreground : Commons.Color.foreground
  readonly property color accent: Commons.Color.accent
  readonly property color urgent: (bar && bar.urgent !== undefined) ? bar.urgent : Commons.Color.urgent
  readonly property color muted: Qt.rgba(fg.r, fg.g, fg.b, 0.55)
  readonly property color cardBg: Qt.rgba(fg.r, fg.g, fg.b, 0.055)
  readonly property color cardBorder: Qt.rgba(fg.r, fg.g, fg.b, 0.13)
  readonly property string fontFamily: (bar && bar.fontFamily !== undefined) ? bar.fontFamily : Commons.Style.font.family

  readonly property var status: backend.status
  readonly property string kind: MiruLogic.stateKind(status, backend.binaryMissing, backend.scanning)
  readonly property bool enrolled: MiruLogic.isEnrolled(status)
  readonly property bool pamWired: MiruLogic.isPamWired(status)
  readonly property string pamService: (status && status.pam && status.pam.service)
    ? MiruLogic.plainText(status.pam.service, 48)
    : "PAM"
  readonly property bool paused: !!(status && status.paused)
  readonly property bool attentionRequired: MiruLogic.isAttentionRequired(status)
  readonly property bool attentionModelLoaded: !(status && status.attention_model_loaded === false)
  readonly property string cameraModality: MiruLogic.cameraModality(status)
  readonly property bool irAvailable: MiruLogic.isIrAvailable(status)
  readonly property bool irEnabled: MiruLogic.isIrEnabled(status)
  readonly property bool irEmitterOff: MiruLogic.isIrEmitterOff(status)
  readonly property bool modalityMismatch: MiruLogic.hasModalityMismatch(status)
  readonly property string cameraLabel: cameraModality === "ir"
    ? strings.t("panel.camera.ir")
    : strings.t("panel.camera.rgb")
  readonly property string cameraShortLabel: cameraModality === "ir"
    ? strings.t("panel.camera.irShort")
    : strings.t("panel.camera.rgb")
  readonly property bool canTogglePause: status && status.reachable && enrolled && pamWired && !backend.actionBusy
  readonly property bool canToggleAttention: status && status.reachable && attentionModelLoaded && !backend.actionBusy && !backend.attentionBusy
  readonly property bool canToggleIr: status && status.reachable && irAvailable && !backend.actionBusy && !backend.irBusy
  readonly property bool canScan: status && status.reachable && enrolled && !paused && !backend.actionBusy
  readonly property var verdict: backend.activeVerdict

  readonly property string badgeText: {
    if (kind === "missing") return strings.t("panel.badge.missing")
    if (kind === "offline") return strings.t("panel.badge.offline")
    if (kind === "scanning") return strings.t("panel.badge.scanning")
    if (kind === "paused") return strings.t("panel.badge.paused")
    if (kind === "notEnrolled") return strings.t("panel.badge.notEnrolled")
    return strings.t("panel.badge.ready")
  }

  readonly property color badgeColor: {
    if (kind === "ready" || kind === "scanning") return root.accent
    if (kind === "offline" || kind === "missing") return root.urgent
    if (kind === "paused") return root.muted
    return root.fg
  }

  implicitWidth: iconButton.implicitWidth
  implicitHeight: iconButton.implicitHeight

  onOpenedChanged: {
    if (opened) backend.refresh()
  }

  function refreshNow() { backend.refresh() }
  function testScan() { if (root.canScan) backend.testScan() }
  function togglePause() { if (root.canTogglePause) backend.setPaused(!root.paused) }
  function toggleAttention() { if (root.canToggleAttention) backend.setRequireAttention(!root.attentionRequired) }
  function toggleIr() { if (root.canToggleIr) backend.setIrEnabled(!root.irEnabled) }

  function verdictText(v) {
    if (!v || !v.outcome) return strings.t("panel.verdict.none")
    if (v.outcome === "unlocked") return strings.t("panel.verdict.unlocked")
    if (v.outcome === "spoof_denied") return strings.t("panel.verdict.spoofDenied")
    if (v.outcome === "no_match") return strings.t("panel.verdict.noMatch")
    if (v.outcome === "no_attention") return strings.t("panel.verdict.noAttention")
    if (v.outcome === "ir_emitter_off") return strings.t("panel.verdict.irEmitterOff")
    if (v.outcome === "modality_mismatch") return strings.t("panel.verdict.modalityMismatch")
    return strings.t("panel.verdict.failed")
  }

  function verdictColor(v) {
    var sev = MiruLogic.verdictSeverity(v)
    if (sev === "good") return root.accent
    if (sev === "bad") return root.urgent
    return root.muted
  }

  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("i18n")
  }

  MiruBackend {
    id: backend
    settings: root.settings
    panelOpen: root.opened
  }

  IpcHandler {
    target: root.ipcTarget
    function open(): void { root.open() }
    function close(): void { root.close() }
    function toggle(): void { root.toggle() }
    function refresh(): string { root.refreshNow(); return "ok" }
    function scan(): string { root.testScan(); return root.canScan ? "ok" : "unavailable" }
  }

  // Open eye (md-eye_outline) when active, slashed eye (md-eye_off_outline) when paused
  Ui.BarIconButton {
    id: iconButton
    anchors.fill: parent
    bar: root.bar
    text: root.paused ? "󰛑" : "󰛐"
    opacity: root.paused ? 0.55 : 1.0
    active: backend.scanning || root.kind === "offline"
    tooltipText: (root.status && root.status.reachable)
      ? MiruLogic.plainText(
          strings.t("panel.tooltip.reachable")
            .arg(root.badgeText)
            .arg(root.cameraShortLabel),
          64)
      : MiruLogic.plainText(
          strings.t("panel.tooltip.unreachable")
            .arg(root.badgeText),
          48)
    onPressed: function(buttonCode) {
      if (buttonCode === Qt.RightButton) {
        root.togglePause()
      } else {
        root.toggle()
      }
    }
  }

  Ui.KeyboardPanel {
    id: panel
    anchorItem: iconButton
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: keyCatcher
    contentWidth: panel.fittedContentWidth(Style.space(316))
    contentHeight: panel.fittedContentHeight(layoutCol.implicitHeight)

    Ui.PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      onActivateRequested: root.testScan()
      onCloseRequested: root.close()

      Column {
        id: layoutCol
        width: parent.width
        spacing: Style.space(12)

        // 1. Minimal header: Miru (見る) + live status pill
        Item {
          width: parent.width
          height: Style.space(26)

          Row {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: Style.space(8)

            Text {
              textFormat: Text.PlainText
              anchors.verticalCenter: parent.verticalCenter
              text: root.paused ? "󰛑" : "󰛐"
              color: root.badgeColor
              font.family: root.fontFamily
              font.pixelSize: Style.font.subtitle + 3
            }

            Text {
              textFormat: Text.PlainText
              anchors.verticalCenter: parent.verticalCenter
              text: strings.t("panel.brand")
              color: root.fg
              font.family: root.fontFamily
              font.pixelSize: Style.font.subtitle
              font.bold: true
            }

            Text {
              textFormat: Text.PlainText
              anchors.verticalCenter: parent.verticalCenter
              text: strings.t("panel.brandJp")
              color: root.muted
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
            }
          }

          // Clickable status pill toggles Active <-> Paused with zero sudo prompt
          Rectangle {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: Style.space(22)
            width: pillRow.implicitWidth + Style.space(14)
            radius: height / 2
            color: pillArea.containsMouse && root.canTogglePause
              ? Qt.rgba(root.badgeColor.r, root.badgeColor.g, root.badgeColor.b, 0.24)
              : Qt.rgba(root.badgeColor.r, root.badgeColor.g, root.badgeColor.b, 0.14)
            border.color: Qt.rgba(root.badgeColor.r, root.badgeColor.g, root.badgeColor.b,
                                  pillArea.containsMouse && root.canTogglePause ? 0.65 : 0.35)
            border.width: 1

            Behavior on color { ColorAnimation { duration: Style.duration(120) } }

            Row {
              id: pillRow
              anchors.centerIn: parent
              spacing: Style.space(5)

              Rectangle {
                width: 6
                height: 6
                radius: 3
                anchors.verticalCenter: parent.verticalCenter
                color: root.paused ? "transparent" : root.badgeColor
                border.color: root.badgeColor
                border.width: root.paused ? 1.5 : 0
              }

              Text {
                textFormat: Text.PlainText
                anchors.verticalCenter: parent.verticalCenter
                text: root.badgeText
                color: root.badgeColor
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
                font.bold: true
              }
            }

            MouseArea {
              id: pillArea
              anchors.fill: parent
              hoverEnabled: true
              enabled: root.canTogglePause
              cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
              onClicked: root.togglePause()
            }
          }
        }

        // Offline / missing callout
        Rectangle {
          visible: root.kind === "missing" || root.kind === "offline"
          width: parent.width
          height: errText.implicitHeight + Style.space(20)
          radius: Style.space(8)
          color: Qt.rgba(root.urgent.r, root.urgent.g, root.urgent.b, 0.08)
          border.color: Qt.rgba(root.urgent.r, root.urgent.g, root.urgent.b, 0.30)
          border.width: 1

          Text {
            id: errText
            textFormat: Text.PlainText
            anchors.fill: parent
            anchors.margins: Style.space(10)
            wrapMode: Text.WordWrap
            text: root.kind === "missing"
              ? strings.t("panel.missingHint")
              : strings.t("panel.offlineHint")
            color: root.fg
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
          }
        }

        // Unwired lock-screen PAM callout (1-click pkexec wire)
        Rectangle {
          visible: root.status && root.status.reachable && !root.pamWired
          width: parent.width
          height: wireCol.implicitHeight + Style.space(20)
          radius: Style.space(8)
          color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.08)
          border.color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.35)
          border.width: 1

          Column {
            id: wireCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Style.space(10)
            spacing: Style.space(8)

            Text {
              textFormat: Text.PlainText
              width: parent.width
              wrapMode: Text.WordWrap
              text: strings.t("panel.unwiredHint").arg(root.pamService)
              color: root.fg
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
            }

            Rectangle {
              width: parent.width
              height: Style.space(30)
              radius: Style.space(6)
              color: wireArea.containsMouse
                ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.30)
                : Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.18)
              border.color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.55)
              border.width: 1

              Text {
                textFormat: Text.PlainText
                anchors.centerIn: parent
                text: backend.actionBusy
                  ? strings.t("panel.action.wiring")
                  : strings.t("panel.action.wireLock")
                color: root.accent
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
                font.bold: true
              }

              MouseArea {
                id: wireArea
                anchors.fill: parent
                hoverEnabled: true
                enabled: !backend.actionBusy
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: backend.wireLockScreen()
              }
            }
          }
        }

        // 2. Single clean status card (plain English, zero ML jargon)
        Rectangle {
          visible: root.status && root.status.reachable
          width: parent.width
          height: cardCol.implicitHeight + Style.space(20)
          radius: Style.space(8)
          color: root.cardBg
          border.color: root.cardBorder
          border.width: 1

          Column {
            id: cardCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Style.space(10)
            spacing: Style.space(9)

            // Row 1: Enrolled profile (consistent left label / right value)
            Item {
              width: parent.width
              height: Style.space(20)

              Text {
                textFormat: Text.PlainText
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: strings.t("panel.row.profile")
                color: root.muted
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
              }

              Text {
                textFormat: Text.PlainText
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: root.enrolled
                  ? root.status.enrolled_users.map(function(u) { return MiruLogic.plainText(u, 28) }).join(", ")
                  : strings.t("panel.notEnrolled")
                color: root.enrolled ? root.fg : root.muted
                font.family: root.fontFamily
                font.pixelSize: Style.font.bodySmall
                font.bold: root.enrolled
              }
            }

            // Hairline divider
            Rectangle {
              width: parent.width
              height: 1
              color: root.cardBorder
            }

            // Row 2: Active camera sensor (RGB vs IR Experimental)
            Item {
              width: parent.width
              height: Style.space(22)

              Text {
                textFormat: Text.PlainText
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: strings.t("panel.row.camera")
                color: root.muted
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
              }

              Rectangle {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                height: Style.space(20)
                width: camPillText.implicitWidth + Style.space(12)
                radius: height / 2
                color: root.cameraModality === "ir"
                  ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.14)
                  : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.06)
                border.color: root.cameraModality === "ir"
                  ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.35)
                  : root.cardBorder
                border.width: 1

                Text {
                  id: camPillText
                  textFormat: Text.PlainText
                  anchors.centerIn: parent
                  text: root.cameraLabel
                  color: root.cameraModality === "ir" ? root.accent : root.fg
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.caption
                  font.bold: true
                }
              }
            }

            // Hairline divider
            Rectangle {
              width: parent.width
              height: 1
              color: root.cardBorder
            }

            // Row 3: Last check verdict + hardware camera vs Miru algorithm breakdown
            Column {
              width: parent.width
              spacing: Style.space(3)

              Item {
                width: parent.width
                height: Style.space(20)

                Text {
                  textFormat: Text.PlainText
                  anchors.left: parent.left
                  anchors.verticalCenter: parent.verticalCenter
                  text: strings.t("panel.row.lastCheck")
                  color: root.muted
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.caption
                }

                Row {
                  anchors.right: parent.right
                  anchors.verticalCenter: parent.verticalCenter
                  spacing: Style.space(5)

                  Text {
                    textFormat: Text.PlainText
                    text: root.paused ? strings.t("panel.verdict.paused") : root.verdictText(root.verdict)
                    color: root.paused ? root.muted : root.verdictColor(root.verdict)
                    font.family: root.fontFamily
                    font.pixelSize: Style.font.caption
                    font.bold: !root.paused && root.verdict !== null
                  }

                  Text {
                    textFormat: Text.PlainText
                    visible: !root.paused && MiruLogic.formatLatency(root.verdict) !== ""
                    text: "· " + MiruLogic.formatLatency(root.verdict)
                    color: root.muted
                    font.family: root.fontFamily
                    font.pixelSize: Style.font.caption
                  }
                }
              }

              Text {
                textFormat: Text.PlainText
                visible: !root.paused && MiruLogic.hasTimingBreakdown(root.verdict)
                width: parent.width
                horizontalAlignment: Text.AlignRight
                elide: Text.ElideRight
                text: strings.t("panel.timing.breakdown")
                  .arg(MiruLogic.formatCameraMs(root.verdict))
                  .arg(MiruLogic.formatInferenceMs(root.verdict))
                color: root.muted
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption - 1
              }
            }

            // Hairline divider
            Rectangle {
              width: parent.width
              height: 1
              color: root.cardBorder
            }

            // Row 4: Attention gate toggle (eyes open & facing screen)
            Item {
              width: parent.width
              height: Math.max(Style.space(28), attLabelCol.implicitHeight)
              opacity: root.attentionModelLoaded ? 1.0 : 0.45

              Column {
                id: attLabelCol
                anchors.left: parent.left
                anchors.right: attSwitch.left
                anchors.rightMargin: Style.space(10)
                anchors.verticalCenter: parent.verticalCenter
                spacing: Style.space(2)

                Text {
                  textFormat: Text.PlainText
                  width: parent.width
                  elide: Text.ElideRight
                  text: strings.t("panel.row.attention")
                  color: root.attentionModelLoaded ? root.fg : root.muted
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.caption
                  font.bold: true
                }

                Text {
                  textFormat: Text.PlainText
                  width: parent.width
                  elide: Text.ElideRight
                  text: root.attentionModelLoaded
                    ? strings.t("panel.row.attentionHint")
                    : strings.t("panel.row.attentionUnavailable")
                  color: root.muted
                  font.family: root.fontFamily
                  font.pixelSize: Math.max(10, Style.font.caption - 1)
                }
              }

              Rectangle {
                id: attSwitch
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: Style.space(34)
                height: Style.space(18)
                radius: height / 2
                color: (root.attentionModelLoaded && root.attentionRequired)
                  ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.30)
                  : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.10)
                border.color: (root.attentionModelLoaded && root.attentionRequired)
                  ? root.accent
                  : root.cardBorder
                border.width: 1

                Behavior on color { ColorAnimation { duration: Style.duration(120) } }

                Rectangle {
                  width: parent.height - 4
                  height: width
                  radius: width / 2
                  y: 2
                  x: (root.attentionModelLoaded && root.attentionRequired)
                    ? parent.width - width - 2
                    : 2
                  color: (root.attentionModelLoaded && root.attentionRequired)
                    ? root.accent
                    : root.muted

                  Behavior on x { NumberAnimation { duration: Style.duration(120) } }
                }

                MouseArea {
                  id: attArea
                  anchors.fill: parent
                  hoverEnabled: true
                  enabled: root.canToggleAttention
                  cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                  onClicked: root.toggleAttention()
                }
              }
            }

            // Hairline divider
            Rectangle {
              width: parent.width
              height: 1
              color: root.cardBorder
            }

            // Row 5: IR camera (Experimental) toggle
            Item {
              width: parent.width
              height: Math.max(Style.space(28), irLabelCol.implicitHeight)
              opacity: root.irAvailable ? 1.0 : 0.45

              Column {
                id: irLabelCol
                anchors.left: parent.left
                anchors.right: irSwitch.left
                anchors.rightMargin: Style.space(10)
                anchors.verticalCenter: parent.verticalCenter
                spacing: Style.space(2)

                Text {
                  textFormat: Text.PlainText
                  width: parent.width
                  elide: Text.ElideRight
                  text: strings.t("panel.row.ir")
                  color: root.irAvailable ? root.fg : root.muted
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.caption
                  font.bold: true
                }

                Text {
                  textFormat: Text.PlainText
                  width: parent.width
                  wrapMode: Text.WordWrap
                  text: root.irEmitterOff
                    ? strings.t("panel.row.irEmitterOff")
                    : (!root.irAvailable
                        ? strings.t("panel.row.irUnavailable")
                        : (root.irEnabled
                            ? strings.t("panel.row.irEnabledHint")
                            : strings.t("panel.row.irDisabledHint")))
                  color: root.irEmitterOff ? root.urgent : root.muted
                  font.family: root.fontFamily
                  font.pixelSize: Math.max(10, Style.font.caption - 1)
                }
              }

              Rectangle {
                id: irSwitch
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: Style.space(34)
                height: Style.space(18)
                radius: height / 2
                color: (root.irAvailable && root.irEnabled)
                  ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.30)
                  : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.10)
                border.color: (root.irAvailable && root.irEnabled)
                  ? root.accent
                  : root.cardBorder
                border.width: 1

                Behavior on color { ColorAnimation { duration: Style.duration(120) } }

                Rectangle {
                  width: parent.height - 4
                  height: width
                  radius: width / 2
                  y: 2
                  x: (root.irAvailable && root.irEnabled)
                    ? parent.width - width - 2
                    : 2
                  color: (root.irAvailable && root.irEnabled)
                    ? root.accent
                    : root.muted

                  Behavior on x { NumberAnimation { duration: Style.duration(120) } }
                }

                MouseArea {
                  id: irArea
                  anchors.fill: parent
                  hoverEnabled: true
                  enabled: root.canToggleIr
                  cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                  onClicked: root.toggleIr()
                }
              }
            }
          }
        }

        // Camera mode changed hint (re-enroll needed for active sensor)
        Rectangle {
          visible: root.status && root.status.reachable && root.modalityMismatch
          width: parent.width
          height: mismatchText.implicitHeight + Style.space(14)
          radius: Style.space(6)
          color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.08)
          border.color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.35)
          border.width: 1

          Text {
            id: mismatchText
            textFormat: Text.PlainText
            anchors.fill: parent
            anchors.margins: Style.space(7)
            wrapMode: Text.WordWrap
            text: strings.t("panel.modalityMismatchHint").arg(root.cameraShortLabel)
            color: root.fg
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
          }
        }

        // Action error callout (e.g. unprivileged toggle error)
        Rectangle {
          visible: backend.actionError !== ""
          width: parent.width
          height: actionErrText.implicitHeight + Style.space(14)
          radius: Style.space(6)
          color: Qt.rgba(root.urgent.r, root.urgent.g, root.urgent.b, 0.08)
          border.color: Qt.rgba(root.urgent.r, root.urgent.g, root.urgent.b, 0.30)
          border.width: 1

          Text {
            id: actionErrText
            textFormat: Text.PlainText
            anchors.fill: parent
            anchors.margins: Style.space(7)
            wrapMode: Text.WordWrap
            text: MiruLogic.plainText(backend.actionError, 160)
            color: root.urgent
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
          }
        }

        // 3. Full-width split action bar
        Row {
          visible: root.status && root.status.reachable
          width: parent.width
          spacing: Style.space(8)
          readonly property real btnW: Math.floor((width - spacing) / 2)

          Rectangle {
            width: parent.btnW
            height: Style.space(34)
            radius: Style.space(8)
            readonly property bool actionable: root.paused ? root.canTogglePause : root.canScan
            color: !actionable
              ? Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.05)
              : (verifyArea.containsMouse
                  ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.28)
                  : Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.18))
            border.color: actionable
              ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.55)
              : root.cardBorder
            border.width: 1

            Behavior on color {
              ColorAnimation { duration: Style.duration(120) }
            }

            Text {
              textFormat: Text.PlainText
              anchors.centerIn: parent
              text: root.paused
                ? strings.t("panel.action.resume")
                : (backend.scanning
                    ? strings.t("panel.action.verifying")
                    : strings.t("panel.action.verify"))
              color: parent.actionable ? root.accent : root.muted
              font.family: root.fontFamily
              font.pixelSize: Style.font.bodySmall
              font.bold: true
            }

            MouseArea {
              id: verifyArea
              anchors.fill: parent
              hoverEnabled: true
              enabled: parent.actionable
              cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
              onClicked: root.paused ? root.togglePause() : root.testScan()
            }
          }

          Rectangle {
            width: parent.btnW
            height: Style.space(34)
            radius: Style.space(8)
            color: enrollArea.containsMouse
              ? Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.11)
              : root.cardBg
            border.color: root.cardBorder
            border.width: 1

            Behavior on color {
              ColorAnimation { duration: Style.duration(120) }
            }

            Text {
              textFormat: Text.PlainText
              anchors.centerIn: parent
              text: root.enrolled
                ? strings.t("panel.action.reenroll")
                : strings.t("panel.action.enroll")
              color: !backend.actionBusy ? root.fg : root.muted
              font.family: root.fontFamily
              font.pixelSize: Style.font.bodySmall
              font.bold: true
            }

            MouseArea {
              id: enrollArea
              anchors.fill: parent
              hoverEnabled: true
              enabled: !backend.actionBusy
              cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
              onClicked: {
                root.close()
                backend.launchEnroll()
              }
            }
          }
        }
      }
    }
  }
}
