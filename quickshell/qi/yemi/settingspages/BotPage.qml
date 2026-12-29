// YEMI-Shell: Settings → Bot (owner, 2026-12-29: "give the bot its own dedicated page, because later it will go through lots of animations"):
// the small bot at the right end of the resting island (../notchbot). What it does when something happens: FaceScripts.qml.
import QtQuick
import QtQuick.Layouts
import qs.qi.ui.settings.widgets
import "../../../look" as Look
import "../../../singletons" as QsSingletons

ContentPage {
    pageTitle: "Bot"
    Look.Section {
        Layout.fillWidth: true
        Look.SwitchTile {
            objectName: "botShown"
            label: "Bot on the island"
            hint: QsSingletons.Flags.islandShowsTime ? "It waits: the date and time are on the island now" : "It rests at the right end, and makes way for messages"
            checked: QsSingletons.Flags.islandBot; onToggled: on => QsSingletons.Flags.islandBot = on
        }
    }
    FaceScripts { objectName: "faceScripts"; Layout.fillWidth: true }
}
