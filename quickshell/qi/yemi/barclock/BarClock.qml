// YEMI-Shell: the date and time on the bar, in the island's design (owner, 2026-12-28; Flags.barClock, Flags.barClockFont;
// designs and fonts in barclock.js). The pills take the island's material and its own clocks (RestFace); "No pill" writes
// straight on the bar in the bar's colour. A pill is as high as the controls button beside it (owner, 2026-12-28). The Settings picker draws its pictures with this too.
import QtQuick
import "../../../singletons" as QsSingletons
import "../notchrest" as NotchRest
import "../bar/bar.js" as Bar
import "barclock.js" as B

Item {
    id: bc
    property string look: "twotone"
    property string font: "grotesk"
    property date now: new Date()
    property bool showDate: true
    property bool showTime: true
    property color color: "white"                 // the bar's own text colour ("No pill")
    property var locale: Qt.locale()
    property bool backed: true                    // its pills have their colour; not while a drawer of the bar is joined to it
    readonly property string design: B.design(look)
    readonly property var face: B.font(font)
    readonly property string day: now.toLocaleString(locale, B.dateFormat(look))
    readonly property color accent: QsSingletons.Theme.vermLit
    objectName: "barClock-" + design
    implicitWidth: Math.ceil(row.implicitWidth)     // whole pixels: the bar's drawer is joined to its sides
    implicitHeight: Bar.HEIGHT

    component Pill: Rectangle {
        default property alias content: inner.data
        objectName: "barPill"
        height: Bar.HEIGHT; radius: height / 2; width: Math.ceil(inner.implicitWidth) + 28
        color: bc.backed ? QsSingletons.IslandTint.pop : "transparent"
        Row { id: inner; anchors.centerIn: parent; height: parent.height; spacing: 9 }
    }
    component Day: Text {
        text: bc.day; textFormat: Text.PlainText; anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        color: "#a8aaa8"; font.family: "Inter Display"; font.pixelSize: 13; font.weight: Font.Medium; font.features: { "tnum": 1 }
    }
    component Time: NotchRest.RestFace { h: 26; anchors.verticalCenter: parent ? parent.verticalCenter : undefined; now: bc.now; accent: bc.accent; showBattery: false }

    Row {
        id: row
        height: parent.height
        spacing: bc.design === "plain" ? 8 : 5

        // 6: the date in a pill of its own
        Pill { visible: bc.design === "split" && bc.showDate; Day { objectName: "barDaySplit"; color: "#d5d6da" } }

        // 1, 3, 4, 5, and the time of 6
        Pill {
            visible: bc.design !== "plain" && (bc.showTime || bc.design !== "split" && bc.showDate)
            Day { objectName: "barDay"; visible: bc.showDate && (bc.design === "twotone" || bc.design === "tiles" || bc.design === "light") }
            Rectangle {
                visible: bc.showDate && bc.design === "badge"
                anchors.verticalCenter: parent.verticalCenter
                width: bd.implicitWidth + 12; height: 18; radius: 9; color: bc.accent
                Day { id: bd; objectName: "barDayBadge"; anchors.centerIn: parent; anchors.verticalCenter: undefined; color: "#16181c"; font.pixelSize: 11; font.weight: Font.Bold }
            }
            Time { visible: bc.showTime; look: bc.design === "tiles" || bc.design === "light" ? bc.design : "twotone"; well: QsSingletons.IslandTint.pillHover }
        }

        // 7: straight on the bar
        Day { objectName: "barDayPlain"; visible: bc.design === "plain" && bc.showDate; color: bc.color; opacity: 0.8
              font.family: bc.face.family; font.pixelSize: bc.face.size; font.weight: Font.Medium }
        Day { objectName: "barTimePlain"; visible: bc.design === "plain" && bc.showTime; text: Qt.formatTime(bc.now, "HH:mm"); color: bc.color
              font.family: bc.face.family; font.pixelSize: bc.face.size + 1; font.weight: Font.Bold }
    }
}
