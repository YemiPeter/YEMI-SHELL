// YEMI-Shell: Settings → Dynamic Island, "General" (owner, 2026-12-27), from rosa's old "Dynamic Island" switches: show the
// island, its sounds, and the way to the Weather page. `topbar` is ShellConfig.options.topbar, `prefs` rosa's Prefs.
import QtQuick
import QtQuick.Layouts
import "../../../look" as Look
import "../../../singletons" as QsSingletons

Look.Section {
    id: card
    objectName: "yemiGeneral"
    property var config: null
    property var prefs: null
    property var topbar: null
    signal openWeather()
    readonly property var lk: QsSingletons.Look
    title: "General"
    Look.SwitchTile {
        label: "Show the island"
        checked: !!card.config && !!card.topbar && card.topbar.notchVisible === true && card.config.s("enabled") === true
        // dashboardEnabled: rosa's old switch that stopped the island opening at all; it has no button any more, so turning
        // the island on also makes sure it opens
        onToggled: on => { card.topbar.notchVisible = on; card.config.setStyle("enabled", on); if (on) card.config.setStyle("dashboardEnabled", true) }
    }
    Look.SwitchTile {
        label: "Island sounds"; hint: "Small sounds when something pops up"
        checked: !!card.prefs && card.prefs.sfxEnabled === true
        onToggled: on => { card.prefs.set("sfxEnabled", on); if (on) card.config.setStyle("sfx", true) }
    }
    Rectangle {
        objectName: "weatherLink"
        Layout.fillWidth: true; implicitHeight: 46; radius: 14; color: hov.hovered ? card.lk.pill : card.lk.well
        Text { x: 14; anchors.verticalCenter: parent.verticalCenter; text: "Weather settings"; color: card.lk.text; font.family: card.lk.font; font.pixelSize: card.lk.size.lg; font.weight: Font.DemiBold }
        Text { anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; text: "\u{f0142}"; color: card.lk.textDim; font.family: card.lk.iconFont; font.pixelSize: 20 }
        HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: card.openWeather() }
        Accessible.role: Accessible.Button; Accessible.name: "Weather settings"
    }
}
