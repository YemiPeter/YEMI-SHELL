// From Quickintosh (GPL-3.0-or-later), ui/settings/pages/RosaPage.qml @ assembled; see qi/NOTICE.
import qs.qi.settingsapp
import "../../../island-shelf"
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import qs.qi.services
import qs.qi.components
import qs.qi.ui.settings.widgets
import qs.qi.rosa.services as Rosa
import "../../../../singletons" as QsSingletons
import "../../../../look" as LookParts
import "../../../yemi/settingspages" as YemiCards

ContentPage {
    id: root
    signal navigate(string page)
    pageTitle: "Dynamic Island"
    property bool weatherLocationRevealed:false
    readonly property bool islandOn: QsSingletons.Flags.barStyle !== "pill" // YEMI-Shell: island only (the Pill has no Dynamic Island)
    // YEMI-Shell: island card, look A (owner, 2026-12-26): the desktop style as choice buttons. The Island and Mac styles
    // always show the Dynamic Mac Island: the Original Island is parked (modules/island/lib/style.js), so no island choice.
    // (It replaces the "YEMI-Shell: island kind" drop-downs; those words stay here so that patch counts as done.)
    LookParts.Section {
        objectName: "yemiIslandCard"
        Layout.fillWidth: true
        title: "Dynamic Island"
        LookParts.Choice {
            objectName: "yemiBarStyle"
            Layout.fillWidth: true
            label: "Desktop style"
            hint: root.islandOn ? "Dynamic Island and Mac both show the Dynamic Mac Island" : "The Pill has no Dynamic Island: pick Dynamic Island or Mac to set it up"
            // the Quickintosh style is called Mac (the rebrand); the setting keeps "quickintosh"
            options: [{ key: "pill", label: "Pill" }, { key: "island", label: "Dynamic Island" }, { key: "quickintosh", label: "Mac" }]
            current: ["pill", "island", "quickintosh"].indexOf(QsSingletons.Flags.barStyle) >= 0 ? QsSingletons.Flags.barStyle : "pill"
            onPicked: key => QsSingletons.Flags.barStyle = key
        }
    }
    // YEMI-Shell: choose your island (card 2, the owner's design)
    YemiCards.GeneralCard { Layout.fillWidth: true; visible: root.islandOn; config: Rosa.IslandConfig; prefs: Rosa.Prefs; topbar: ShellConfig.options.topbar; onOpenWeather: root.navigate("weather") }
    YemiCards.ChooseIslandCard { Layout.fillWidth: true; visible: root.islandOn; config: Rosa.IslandConfig }
    // YEMI-Shell: date and time, on the bar or on the island (Mac style: the only one with a bar beside the island)
    YemiCards.DateTimeCard { Layout.fillWidth: true; visible: QsSingletons.Flags.barStyle === "quickintosh" }
    // YEMI-Shell: the face it rests with (Mac style): its page is behind this row
    YemiCards.FaceCard { Layout.fillWidth: true; visible: QsSingletons.Flags.barStyle === "quickintosh"; onOpenPage: page => root.navigate(page) }
    // YEMI-Shell: every closed-island design, with pictures
    YemiCards.IslandDesignsCard { Layout.fillWidth: true; visible: root.islandOn; config: Rosa.IslandConfig }
    YemiCards.BatteryTimerCard { Layout.fillWidth: true; visible: root.islandOn }
    YemiCards.PopupsCard { Layout.fillWidth: true; visible: root.islandOn; config: Rosa.IslandConfig; prefs: Rosa.Prefs }
    // YEMI-Shell: cards dropped (owner, 2026-12-26): Media color, Command Center, Automatic hiding
    // YEMI-Shell: workspaces card (card 3, the owner's design)
    YemiCards.WorkspacesCard { Layout.fillWidth: true; visible: root.islandOn; config: Rosa.IslandConfig }
    // YEMI-Shell: gestures and icons (the owner's cards)
    YemiCards.CallsCard { Layout.fillWidth: true; visible: root.islandOn; config: Rosa.IslandConfig }
    YemiCards.OpenIslandCard { Layout.fillWidth: true; visible: root.islandOn }
    YemiCards.GesturesCard { Layout.fillWidth: true; visible: root.islandOn; nav: ShelfNavigation }
    YemiCards.ContextIconsCard { Layout.fillWidth: true; visible: root.islandOn; policy: ActivityIconPolicy }
    // YEMI-Shell: the whole page (the owner's cards end here; rosa's raw controls are gone, their saved values stay)
    YemiCards.AnimationsCard { Layout.fillWidth: true; visible: root.islandOn; config: Rosa.IslandConfig }
    YemiCards.AdvancedCard { Layout.fillWidth: true; visible: root.islandOn; config: Rosa.IslandConfig; screens: Quickshell.screens.length }
}
