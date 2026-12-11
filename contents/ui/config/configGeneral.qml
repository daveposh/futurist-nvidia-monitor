import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: configGeneral

    property alias cfg_pollInterval: pollIntervalSpin.value
    property alias cfg_themeIndex: themeCombo.currentIndex
    property alias cfg_bgOpacity: bgOpacitySlider.value
    property alias cfg_showGraph: showGraphCheck.checked
    property alias cfg_showExtraMetrics: showExtraMetricsCheck.checked

    Kirigami.FormLayout {
        anchors.fill: parent

        Controls.ComboBox {
            id: themeCombo
            Kirigami.FormData.label: i18n("HUD Theme:")
            model: [
                i18n("Cyber Cyan (NEXUS)"),
                i18n("NVIDIA Emerald"),
                i18n("Crimson Redline"),
                i18n("Synthwave Ultraviolet")
            ]
        }

        Controls.SpinBox {
            id: pollIntervalSpin
            Kirigami.FormData.label: i18n("Refresh Interval (ms):")
            from: 500
            to: 10000
            stepSize: 250
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Chassis Opacity:")
            spacing: Kirigami.Units.smallSpacing

            Controls.Slider {
                id: bgOpacitySlider
                from: 30
                to: 100
                stepSize: 2
                Layout.preferredWidth: 180
            }

            Controls.Label {
                text: Math.round(bgOpacitySlider.value) + "%"
                font.family: "Hack"
            }
        }

        Controls.CheckBox {
            id: showGraphCheck
            Kirigami.FormData.label: i18n("Telemetry Deck:")
            text: i18n("Show multi-channel oscilloscope graph")
        }

        Controls.CheckBox {
            id: showExtraMetricsCheck
            text: i18n("Show bottom core clocks, thermal & fan strip")
        }
    }
}
