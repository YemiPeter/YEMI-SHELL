// YEMI-Shell: the island's Wi-Fi strip (owner's picks, 2026-12-24: W1, W3-W10, the Bluetooth strip's style).
// Every network event in one slim strip: the owner's pill Wi-Fi glyph with arcs lit by signal (a cable,
// phone or shield icon for cable, hotspot and VPN), the name and a status line on the left, the detail on
// the right, kept short: the band, today's data on a metered link, the cable speed, or a round key:
// settings (no internet) / open (sign-in page). Never wider than 250 (notchwifi.js MAX_W). Warnings in amber, a lost network in quiet grey. As it
// appears the glyph slides in. Reads services/NetEvents.qml; rosa's pill shows it for "net" flashes and
// while a problem holds (patch rosanetstrip in qi/tools/qi-yemi.py).
import QtQuick
import Quickshell
import "../../../services" as QsServices
import "../../../singletons" as QsSingletons
import "../../../modules/pill" as Pill
import "notchwifi.js" as W
import "../notchwidgets" as NW

Item {
    id: strip
    objectName: "notchNetStrip"
    property bool active: false
    readonly property var ev: QsServices.NetEvents.last
    readonly property real today: QsServices.StatsHistory.today.rx + QsServices.StatsHistory.today.tx
    readonly property var det: W.detail(ev, today)
    readonly property string glyph: W.icon(ev)
    readonly property color cream: QsSingletons.Theme.cream
    readonly property color accent: QsSingletons.Theme.vermLit
    readonly property color amber: "#f59e0b"

    property real slide: 0
    onActiveChanged: if (active) { slide = 1; slideIn.restart() }
    NumberAnimation { id: slideIn; target: strip; property: "slide"; from: 1; to: 0; duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.6 }

    Row {
        anchors.left: parent.left; anchors.leftMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10
        // the icon on a raised grey key (pop-ups look A): the arcs keep the wallpaper's colour
        NW.IconKey {
            id: icon
            objectName: "notchNetIcon"
            size: 26
            filled: false
            anchors.verticalCenter: parent.verticalCenter
            transform: Translate { x: -14 * strip.slide }
            opacity: 1 - strip.slide
            Pill.WifiGlyph {
                anchors.fill: parent; anchors.margins: 4
                visible: strip.glyph === "wifi"
                level: W.arcs(strip.ev)
                on: !W.quiet(strip.ev)
            }
            Text {
                anchors.centerIn: parent
                visible: strip.glyph !== "wifi"
                text: strip.glyph
                font.family: "Material Design Icons"; font.pixelSize: 17
                color: W.quiet(strip.ev) ? "#6b6b70" : strip.ev && strip.ev.kind === "vpnOn" ? "#2dd4bf" : strip.accent
            }
            Rectangle {   // the "!" when the internet does not get through
                visible: !!strip.ev && (strip.ev.kind === "noInternet" || strip.ev.kind === "portal")
                anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: -4
                width: 11; height: 11; radius: 5.5; color: strip.amber
                Text { anchors.centerIn: parent; text: "!"; color: "black"; font.pixelSize: 8; font.weight: Font.Bold }
            }
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            Text {
                objectName: "notchNetName"
                width: Math.min(implicitWidth, strip.width - right.width - 52)
                elide: Text.ElideRight
                text: W.title(strip.ev)
                color: W.quiet(strip.ev) ? "#8e8e93" : strip.cream
                font.family: QsSingletons.Theme.font; font.pixelSize: 12; font.weight: Font.DemiBold
            }
            Text {
                objectName: "notchNetStatus"
                width: Math.min(implicitWidth, strip.width - right.width - 52)
                elide: Text.ElideRight
                text: W.status(strip.ev)
                color: W.warn(strip.ev) ? strip.amber : W.quiet(strip.ev) ? "#6b6b70" : "#8e8e93"
                font.family: QsSingletons.Theme.font; font.pixelSize: 10
            }
        }
    }

    Item {
        id: right
        objectName: "notchNetDetail"
        anchors.right: parent.right; anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        width: key.visible ? key.width : label.visible ? label.implicitWidth + 16 : 0
        height: 24
        Text {
            id: label
            objectName: "notchNetDetailText"
            anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
            visible: typeof strip.det === "string" && strip.det !== ""
            text: visible ? strip.det : ""
            // a lifted pill behind the detail (pop-ups look A)
            NW.LiftCard { anchors.fill: parent; anchors.margins: -5; anchors.leftMargin: -8; anchors.rightMargin: -8; z: -1; radius: height / 2 }
            color: "#8e8e93"
            font.family: QsSingletons.Theme.font; font.pixelSize: 11
        }
        Rectangle {   // a round key: settings (no internet) or open (sign-in page)
            id: key
            objectName: "notchNetKey"
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            visible: !!strip.det && typeof strip.det === "object"
            readonly property string word: visible ? strip.det.button : ""
            width: 24; height: 24; radius: 12
            color: word === "open" ? strip.accent : keyHover.hovered ? "#34343a" : "#26262a"
            scale: keyHover.hovered ? 1.08 : 1
            Behavior on scale { NumberAnimation { duration: 120 } }
            Text {
                anchors.centerIn: parent
                text: key.word === "open" ? "󰏌" : "󰒓"
                font.family: "Material Design Icons"; font.pixelSize: 14
                color: key.word === "open" ? "white" : strip.cream
            }
            HoverHandler { id: keyHover; cursorShape: Qt.PointingHandCursor }
            TapHandler {
                onTapped: {
                    if (key.word === "open") Quickshell.execDetached(["xdg-open", "http://neverssl.com"]);
                    else Quickshell.execDetached(["env", "XDG_CURRENT_DESKTOP=GNOME", "gnome-control-center", "wifi"]);
                }
            }
            Accessible.role: Accessible.Button
            Accessible.name: key.word === "open" ? "Open the sign-in page" : "Wi-Fi settings"
        }
    }
}
