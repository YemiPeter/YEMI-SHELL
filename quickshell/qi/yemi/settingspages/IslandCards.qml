// YEMI-Shell: Settings → Bar & Island → Island → Cards (owner's drawing, 2026-12-28): which cards the open island has, and their
// order. The Widgets page's list is the island's own (Flags.islandWidgets; its Edit and Add keys change it too), the five on the
// Extensions page have a switch each (Flags.island*Card). Logic in barisland.js.
import QtQuick
import QtQuick.Layouts
import "../../../look" as Look
import "../../../singletons" as QsSingletons
import "../notchwidgets/notchwidgets.js" as W
import "barisland.js" as B
import "islandpage.js" as P

ColumnLayout {
    id: cards
    readonly property var lk: QsSingletons.Look
    readonly property var strip: W.normalize(QsSingletons.Flags.islandWidgets)
    property var list: []                      // all of them; a card keeps its place here while it is switched off
    // a change made on the island: its order counts, unless it is the one this page just made
    onStripChanged: if (JSON.stringify(list.filter(k => strip.indexOf(k) >= 0)) !== JSON.stringify(strip)) list = B.order(strip, W.ORDER)
    Component.onCompleted: list = B.order(strip, W.ORDER)
    function move(key, by) { const to = B.shift(list, strip, key, by); if (to === list) return; list = to; QsSingletons.Flags.islandWidgets = to.filter(k => strip.indexOf(k) >= 0) }
    spacing: 18

    Look.Section {
        title: "Widgets page"
        Layout.fillWidth: true
        Item {
            id: rows
            objectName: "widgetCards"
            Layout.fillWidth: true; implicitHeight: W.ORDER.length * 62
            Repeater {
                model: W.ORDER                     // the rows stay, only their places change: a moved one slides
                Look.SettingRow {
                    id: line
                    required property string modelData
                    readonly property int place: Math.max(0, cards.list.indexOf(modelData))
                    objectName: "widget-" + modelData
                    width: rows.width; height: 62; y: place * 62
                    Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    label: W.CATALOG[modelData].title
                    checked: cards.strip.indexOf(modelData) >= 0
                    onToggled: QsSingletons.Flags.islandWidgets = B.flip(cards.list, cards.strip, modelData)
                    component Arrow: Look.Key {
                        property int by: 1
                        objectName: (by < 0 ? "up-" : "down-") + line.modelData
                        implicitWidth: 34; implicitHeight: 34
                        visible: line.checked
                        enabled: B.shift(cards.list, cards.strip, line.modelData, by) !== cards.list
                        Accessible.name: "Move " + line.label + (by < 0 ? " up" : " down")
                        onPressed: cards.move(line.modelData, by)
                        Text { anchors.centerIn: parent; text: parent.by < 0 ? "\u{f0143}" : "\u{f0140}"; color: cards.lk.text; font.family: cards.lk.iconFont; font.pixelSize: 20 }
                    }
                    Arrow { by: -1 }
                    Arrow { by: 1 }
                }
            }
        }
    }
    Look.Section {
        title: "Extensions page"
        Layout.fillWidth: true
        Repeater {
            model: P.CARDS
            Look.SettingRow {
                required property var modelData
                objectName: "card-" + modelData.flag
                label: modelData.name
                checked: QsSingletons.Flags[modelData.flag] === true
                onToggled: on => QsSingletons.Flags[modelData.flag] = on
            }
        }
    }
}
