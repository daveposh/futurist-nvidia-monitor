import QtQuick
import QtQuick.Layouts
import "components" as Components

Item {
    id: fullRep

    Layout.preferredWidth: 340
    Layout.preferredHeight: 320
    Layout.minimumWidth: 260
    Layout.minimumHeight: 240

    readonly property real uiScale: Math.max(0.82, Math.min(1.65, Math.min(width / 340.0, height / 320.0)))

    readonly property color stageColor: {
        switch (root.effectiveFireStage) {
        case 1: return "#ff8822";
        case 2: return "#ffa833";
        case 3: return "#ff5500";
        case 4: return "#ff2a3c";
        default: return root.primaryColor;
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Math.round(8 * fullRep.uiScale)
        spacing: Math.round(4 * fullRep.uiScale)

        // Frameless RTX 5090 FE floating with dynamic Smolder / Smoke / Fire / Blazing Fire
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            Components.GpuFireFx {
                anchors.fill: parent
                fireStage: root.effectiveFireStage
                accentColor: fullRep.stageColor
            }

            // Minimal floating temp / fire-stage readout at top-right of the card
            Row {
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.topMargin: Math.round(4 * fullRep.uiScale)
                anchors.rightMargin: Math.round(6 * fullRep.uiScale)
                spacing: Math.round(8 * fullRep.uiScale)

                Text {
                    visible: root.effectiveFireStage > 0 || root.previewStageOverride >= 0
                    text: root.previewStageOverride >= 0 ? (root.fireStageLabel + " · TEST") : root.fireStageLabel
                    color: fullRep.stageColor
                    font.family: "Hack"
                    font.pixelSize: Math.round(11 * fullRep.uiScale)
                    font.bold: true
                    style: Text.Outline
                    styleColor: "#d9000000"
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: Math.round(root.gpuTemp) + "°C"
                    color: root.gpuTemp >= 82 ? root.criticalColor
                         : (root.gpuTemp >= 70 ? root.warningColor : "#e6f2ff")
                    font.family: "Hack"
                    font.pixelSize: Math.round(15 * fullRep.uiScale)
                    font.bold: true
                    style: Text.Outline
                    styleColor: "#d9000000"
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.cyclePreviewStage()
            }
        }

        // Frameless 3-column telemetry readout floating cleanly below the 5090 FE
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Math.round(10 * fullRep.uiScale)
            Layout.rightMargin: Math.round(10 * fullRep.uiScale)
            implicitHeight: Math.round(52 * fullRep.uiScale)
            spacing: Math.round(14 * fullRep.uiScale)

            // VRAM
            ColumnLayout {
                Layout.fillWidth: true
                spacing: Math.round(3 * fullRep.uiScale)

                Text {
                    text: "VRAM"
                    color: root.secondaryColor
                    font.family: "Fira Sans Condensed"
                    font.pixelSize: Math.round(11 * fullRep.uiScale)
                    font.bold: true
                    font.letterSpacing: 1.2
                    style: Text.Outline
                    styleColor: "#d9000000"
                }

                Row {
                    spacing: 3
                    Text {
                        id: vramVal
                        text: root.vramUsedGiB.toFixed(1)
                        color: "#ffffff"
                        font.family: "Hack"
                        font.pixelSize: Math.round(19 * fullRep.uiScale)
                        font.bold: true
                        style: Text.Outline
                        styleColor: "#e6000000"
                    }
                    Text {
                        text: "/" + root.vramTotalGiB.toFixed(0) + "G"
                        color: "#c0d4e8"
                        font.family: "Hack"
                        font.pixelSize: Math.round(11 * fullRep.uiScale)
                        style: Text.Outline
                        styleColor: "#e6000000"
                        anchors.baseline: vramVal.baseline
                    }
                }

                Components.SegmentedBar {
                    Layout.fillWidth: true
                    implicitHeight: Math.round(7 * fullRep.uiScale)
                    ratio: root.vramPercent / 100.0
                    accentColor: root.secondaryColor
                    warningColor: root.warningColor
                    criticalColor: root.criticalColor
                }
            }

            // GPU PROCESSES
            ColumnLayout {
                Layout.preferredWidth: Math.round(72 * fullRep.uiScale)
                spacing: Math.round(1 * fullRep.uiScale)

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "PROCS"
                    color: root.primaryColor
                    font.family: "Fira Sans Condensed"
                    font.pixelSize: Math.round(11 * fullRep.uiScale)
                    font.bold: true
                    font.letterSpacing: 1.2
                    style: Text.Outline
                    styleColor: "#d9000000"
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: String(root.gpuProcCount)
                    color: "#ffffff"
                    font.family: "Hack"
                    font.pixelSize: Math.round(24 * fullRep.uiScale)
                    font.bold: true
                    style: Text.Outline
                    styleColor: "#e6000000"
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.gpuComputeProcCount > 0 ? (root.gpuComputeProcCount + " COMPUTE") : "ACTIVE"
                    color: "#c0d4e8"
                    font.family: "Hack"
                    font.pixelSize: Math.round(9 * fullRep.uiScale)
                    style: Text.Outline
                    styleColor: "#e6000000"
                }
            }

            // POWER
            ColumnLayout {
                Layout.fillWidth: true
                spacing: Math.round(3 * fullRep.uiScale)

                Text {
                    Layout.alignment: Qt.AlignRight
                    text: "POWER"
                    color: fullRep.stageColor
                    font.family: "Fira Sans Condensed"
                    font.pixelSize: Math.round(11 * fullRep.uiScale)
                    font.bold: true
                    font.letterSpacing: 1.2
                    style: Text.Outline
                    styleColor: "#d9000000"
                }

                Row {
                    Layout.alignment: Qt.AlignRight
                    spacing: 3
                    Text {
                        id: pwrVal
                        text: Math.round(root.powerDraw) + "W"
                        color: "#ffffff"
                        font.family: "Hack"
                        font.pixelSize: Math.round(19 * fullRep.uiScale)
                        font.bold: true
                        style: Text.Outline
                        styleColor: "#e6000000"
                    }
                    Text {
                        text: "/" + Math.round(root.powerLimit)
                        color: "#c0d4e8"
                        font.family: "Hack"
                        font.pixelSize: Math.round(11 * fullRep.uiScale)
                        style: Text.Outline
                        styleColor: "#e6000000"
                        anchors.baseline: pwrVal.baseline
                    }
                }

                Components.SegmentedBar {
                    Layout.fillWidth: true
                    implicitHeight: Math.round(7 * fullRep.uiScale)
                    ratio: root.powerPercent / 100.0
                    accentColor: fullRep.stageColor
                    warningColor: root.warningColor
                    criticalColor: root.criticalColor
                }
            }
        }
    }
}
