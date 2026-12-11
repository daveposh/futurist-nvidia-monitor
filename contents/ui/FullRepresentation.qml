import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import "components" as Components

Item {
    id: fullRep

    Layout.preferredWidth: 340
    Layout.preferredHeight: 320
    Layout.minimumWidth: 260
    Layout.minimumHeight: 240

    property bool showProcesses: false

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
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: Math.round(12 * fullRep.uiScale)
        anchors.rightMargin: Math.round(12 * fullRep.uiScale)
        spacing: Math.round(2 * fullRep.uiScale)

        // Frameless RTX 5090 FE floating with dynamic Smolder / Smoke / Fire / Blazing Fire
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(fullRep.height - Math.round(68 * fullRep.uiScale), Math.round(215 * fullRep.uiScale))
            Layout.minimumHeight: Math.round(120 * fullRep.uiScale)

            Components.GpuFireFx {
                anchors.fill: parent
                opacity: fullRep.showProcesses ? 0.22 : 1.0
                fireStage: root.effectiveFireStage
                accentColor: fullRep.stageColor

                Behavior on opacity {
                    NumberAnimation { duration: 180 }
                }
            }

            // Click 5090 FE to open/close GPU Process Manager
            MouseArea {
                anchors.fill: parent
                enabled: !fullRep.showProcesses
                cursorShape: Qt.PointingHandCursor
                onClicked: fullRep.showProcesses = true
            }

            // Minimal floating temp / fire-stage readout right above the 5090 FE
            Row {
                id: tempRow
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.topMargin: Math.round(16 * fullRep.uiScale)
                anchors.rightMargin: Math.round(14 * fullRep.uiScale)
                spacing: Math.round(8 * fullRep.uiScale)
                visible: !fullRep.showProcesses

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
                anchors.fill: tempRow
                visible: tempRow.visible
                cursorShape: Qt.PointingHandCursor
                onClicked: root.cyclePreviewStage()
            }

            // GPU Process Manager Overlay (shown when user clicks widget)
            Rectangle {
                id: procOverlay
                anchors.fill: parent
                anchors.margins: Math.round(4 * fullRep.uiScale)
                visible: fullRep.showProcesses
                radius: 8
                color: Qt.rgba(0.03, 0.05, 0.09, 0.90)
                border.width: 1
                border.color: Qt.rgba(root.primaryColor.r, root.primaryColor.g, root.primaryColor.b, 0.40)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Math.round(10 * fullRep.uiScale)
                    spacing: Math.round(6 * fullRep.uiScale)

                    // Overlay Header
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            text: "GPU PROCESSES (" + root.gpuProcCount + ")"
                            color: root.primaryColor
                            font.family: "Fira Sans Condensed"
                            font.pixelSize: Math.round(13 * fullRep.uiScale)
                            font.bold: true
                            font.letterSpacing: 1.2
                            Layout.fillWidth: true
                        }

                        Rectangle {
                            implicitWidth: Math.round(22 * fullRep.uiScale)
                            implicitHeight: Math.round(20 * fullRep.uiScale)
                            radius: 4
                            color: closeMouse.containsMouse
                                ? Qt.rgba(root.primaryColor.r, root.primaryColor.g, root.primaryColor.b, 0.25)
                                : Qt.rgba(1, 1, 1, 0.08)

                            Text {
                                anchors.centerIn: parent
                                text: "✕"
                                color: "#e6f2ff"
                                font.family: "Hack"
                                font.pixelSize: Math.round(11 * fullRep.uiScale)
                                font.bold: true
                            }

                            MouseArea {
                                id: closeMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: fullRep.showProcesses = false
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 1
                        color: Qt.rgba(root.primaryColor.r, root.primaryColor.g, root.primaryColor.b, 0.22)
                    }

                    // Process List
                    ListView {
                        id: procList
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: Math.round(4 * fullRep.uiScale)
                        model: root.gpuProcesses

                        Controls.ScrollBar.vertical: Controls.ScrollBar {
                            policy: Controls.ScrollBar.AsNeeded
                        }

                        delegate: Rectangle {
                            required property var modelData
                            width: procList.width
                            height: Math.round(34 * fullRep.uiScale)
                            radius: 4
                            color: rowMouse.containsMouse
                                ? Qt.rgba(1, 1, 1, 0.08)
                                : Qt.rgba(1, 1, 1, 0.03)
                            border.width: 1
                            border.color: modelData.isCompute
                                ? Qt.rgba(root.secondaryColor.r, root.secondaryColor.g, root.secondaryColor.b, 0.30)
                                : Qt.rgba(1, 1, 1, 0.07)

                            MouseArea {
                                id: rowMouse
                                anchors.fill: parent
                                hoverEnabled: true
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Math.round(7 * fullRep.uiScale)
                                anchors.rightMargin: Math.round(6 * fullRep.uiScale)
                                spacing: Math.round(6 * fullRep.uiScale)

                                // Type badge (C = Compute, G = Graphics)
                                Rectangle {
                                    implicitWidth: Math.round(22 * fullRep.uiScale)
                                    implicitHeight: Math.round(16 * fullRep.uiScale)
                                    radius: 3
                                    color: modelData.isCompute
                                        ? Qt.rgba(root.secondaryColor.r, root.secondaryColor.g, root.secondaryColor.b, 0.22)
                                        : Qt.rgba(1, 1, 1, 0.08)

                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.type
                                        color: modelData.isCompute ? root.secondaryColor : "#9ab0c7"
                                        font.family: "Hack"
                                        font.pixelSize: Math.round(9 * fullRep.uiScale)
                                        font.bold: true
                                    }
                                }

                                // Process name & PID
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0

                                    Text {
                                        text: modelData.name
                                        color: "#f2f8ff"
                                        font.family: "Hack"
                                        font.pixelSize: Math.round(11 * fullRep.uiScale)
                                        font.bold: true
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }

                                    Text {
                                        text: modelData.name !== modelData.shortName
                                            ? ("PID " + modelData.pid + " · " + modelData.shortName)
                                            : ("PID " + modelData.pid)
                                        color: "#7f97b0"
                                        font.family: "Hack"
                                        font.pixelSize: Math.round(9 * fullRep.uiScale)
                                    }
                                }

                                // Per-process VRAM (for compute processes)
                                Text {
                                    visible: modelData.vramMB > 0
                                    text: modelData.vramMB >= 1024
                                        ? (modelData.vramMB / 1024.0).toFixed(1) + "G"
                                        : Math.round(modelData.vramMB) + "M"
                                    color: root.secondaryColor
                                    font.family: "Hack"
                                    font.pixelSize: Math.round(11 * fullRep.uiScale)
                                    font.bold: true
                                }

                                // Kill button
                                Rectangle {
                                    implicitWidth: killTxt.implicitWidth + Math.round(12 * fullRep.uiScale)
                                    implicitHeight: Math.round(21 * fullRep.uiScale)
                                    radius: 3
                                    color: killMouse.containsMouse
                                        ? Qt.rgba(1.0, 0.16, 0.25, 0.85)
                                        : Qt.rgba(1.0, 0.16, 0.25, 0.22)
                                    border.width: 1
                                    border.color: Qt.rgba(1.0, 0.20, 0.30, killMouse.containsMouse ? 1.0 : 0.65)

                                    Text {
                                        id: killTxt
                                        anchors.centerIn: parent
                                        text: "KILL"
                                        color: killMouse.containsMouse ? "#ffffff" : "#ff6677"
                                        font.family: "Hack"
                                        font.pixelSize: Math.round(9 * fullRep.uiScale)
                                        font.bold: true
                                    }

                                    MouseArea {
                                        id: killMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.killProcess(modelData.pid)
                                    }
                                }
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: procList.count === 0
                            text: "No active GPU processes"
                            color: "#7f97b0"
                            font.family: "Hack"
                            font.pixelSize: Math.round(11 * fullRep.uiScale)
                        }
                    }
                }
            }
        }

        // Frameless 3-column telemetry readout tightly grouped below the 5090 FE
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: Math.min(parent.width, Math.round(280 * fullRep.uiScale))
            Layout.fillHeight: false
            Layout.preferredHeight: Math.round(52 * fullRep.uiScale)
            spacing: Math.round(10 * fullRep.uiScale)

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

            // GPU PROCESSES (clickable toggle)
            Item {
                Layout.preferredWidth: Math.round(72 * fullRep.uiScale)
                implicitHeight: Math.round(52 * fullRep.uiScale)

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: Math.round(1 * fullRep.uiScale)

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "PROCS"
                        color: fullRep.showProcesses ? "#ffffff" : root.primaryColor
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
                        text: fullRep.showProcesses ? "CLOSE ✕" : (root.gpuComputeProcCount > 0 ? (root.gpuComputeProcCount + " COMPUTE") : "ACTIVE")
                        color: fullRep.showProcesses ? root.primaryColor : "#c0d4e8"
                        font.family: "Hack"
                        font.pixelSize: Math.round(9 * fullRep.uiScale)
                        style: Text.Outline
                        styleColor: "#e6000000"
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: fullRep.showProcesses = !fullRep.showProcesses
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
