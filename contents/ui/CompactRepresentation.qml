import QtQuick
import QtQuick.Layouts

Item {
    id: compactRep

    Layout.minimumWidth: badgeRow.implicitWidth + 18
    Layout.preferredWidth: badgeRow.implicitWidth + 18
    Layout.minimumHeight: 28
    Layout.preferredHeight: 32

    Rectangle {
        anchors.fill: parent
        anchors.margins: 2
        radius: 4
        color: compactMouse.containsMouse
            ? Qt.rgba(root.bgDarkColor.r, root.bgDarkColor.g, root.bgDarkColor.b, 0.95)
            : Qt.rgba(root.bgDarkColor.r, root.bgDarkColor.g, root.bgDarkColor.b, 0.80)
        border.width: 1
        border.color: Qt.rgba(root.primaryColor.r, root.primaryColor.g, root.primaryColor.b, compactMouse.containsMouse ? 0.9 : 0.45)

        Rectangle {
            width: 3
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.margins: 3
            radius: 1
            color: root.gpuOnline ? root.primaryColor : root.criticalColor
        }

        RowLayout {
            id: badgeRow
            anchors.centerIn: parent
            anchors.leftMargin: 8
            spacing: 6

            Text {
                text: "⚡" + root.powerDraw.toFixed(0) + "W"
                color: root.primaryColor
                font.family: "Hack"
                font.pixelSize: 11
                font.bold: true
            }

            Text {
                text: "|"
                color: Qt.rgba(root.primaryColor.r, root.primaryColor.g, root.primaryColor.b, 0.4)
                font.family: "Hack"
                font.pixelSize: 11
            }

            Text {
                text: "VRAM " + root.vramUsedGiB.toFixed(1) + "G"
                color: root.secondaryColor
                font.family: "Hack"
                font.pixelSize: 11
                font.bold: true
            }

            Text {
                text: "|"
                color: Qt.rgba(root.primaryColor.r, root.primaryColor.g, root.primaryColor.b, 0.4)
                font.family: "Hack"
                font.pixelSize: 11
            }

            Text {
                text: root.gpuProcCount + " PROCS"
                color: root.tertiaryColor
                font.family: "Hack"
                font.pixelSize: 11
                font.bold: true
            }
        }
    }

    MouseArea {
        id: compactMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.expanded = !root.expanded
    }
}
