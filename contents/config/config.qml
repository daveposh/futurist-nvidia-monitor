import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory {
        name: i18n("HUD Settings")
        icon: "utilities-system-monitor"
        source: "config/configGeneral.qml"
    }
}
