pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Quickshell
import "Singletons"
import "../common"
import qs.services as QsServices


Item {
    id: hover
    required property var pill
    // Items the pill reads for its own geometry (soul anchor, hover width).
    property alias hoverRow: hoverRow
    property alias ws: ws
    property alias wifiIcon: wifiIcon
    property alias batteryIcon: batteryIcon
    property alias inboxIcon: inboxIcon
    property alias mixerIcon: mixerIcon
    property alias sysmonIcon: sysmonIcon
    property alias recorderIcon: recorderIcon
    property alias settingsIcon: settingsIcon
    property alias powerIcon: powerIcon
    anchors.fill: parent
    opacity: pill.mode === "hover" ? Math.pow(pill.morphCloseness, 1.2) : 0
    visible: true
    Behavior on opacity { NumberAnimation { duration: pill.mode === "hover" ? Motion.fast : 40 } }

    readonly property bool live: pill.mode === "hover"

    Row {
        id: hoverRow
        anchors.centerIn: parent
        spacing: 20 * pill.s

        Workspaces {
            id: ws
            anchors.verticalCenter: parent.verticalCenter
            width: implicitWidth
            screenName: pill.screenName
            s: pill.s
            gap: 8 * pill.s
            enabled: hover.live
            onHoverIndexChanged: if (hoverIndex >= 0) {
                pill.soulTarget = "ws";
                pill.soulWsIndex = hoverIndex;
            }
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 1
            height: 22 * pill.s
            color: Theme.hair
        }

        Item {
            anchors.verticalCenter: parent.verticalCenter
            width: hoverClock.implicitWidth
            height: hoverClock.implicitHeight

            Column {
                id: hoverClock
                anchors.centerIn: parent
                spacing: 2 * pill.s
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: pill.pillClock.hhmm
                    color: Theme.cream
                    font.family: Theme.font
                    font.pixelSize: 18 * pill.s
                    font.weight: Font.DemiBold
                    font.features: { "tnum": 1 }
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: pill.pillClock.date
                    color: Theme.dim
                    font.family: Theme.font
                    font.pixelSize: 8.5 * pill.s
                    font.weight: Font.Medium
                    font.capitalization: Font.AllUppercase
                    font.letterSpacing: 1.6 * pill.s
                }
            }

            MouseArea {
                anchors.centerIn: parent
                width: hoverClock.implicitWidth + 22 * pill.s
                height: hoverClock.implicitHeight + 10 * pill.s
                enabled: hover.live
                cursorShape: Qt.PointingHandCursor
                onClicked: pill.requestSurface("calendar")
            }
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 1
            height: 22 * pill.s
            color: Theme.hair
        }

        Row {
            id: statusRow
            anchors.verticalCenter: parent.verticalCenter
            spacing: 12 * pill.s

            Row {
                id: weatherGlance
                anchors.verticalCenter: parent.verticalCenter
                visible: Weather.ready
                spacing: 5 * pill.s

                HoverHandler {
                    cursorShape: Qt.PointingHandCursor
                    enabled: hover.live
                }
                TapHandler {
                    enabled: hover.live
                    onTapped: pill.requestSurface("calendar")
                }

                GlyphIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 16 * pill.s
                    height: 16 * pill.s
                    name: Weather.glyphFor(Weather.codeNow, Weather.isDay)
                    color: Theme.subtle
                    stroke: 1.8
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Weather.tempNow + "°"
                    color: Theme.subtle
                    font.family: Theme.font
                    font.pixelSize: 12.5 * pill.s
                    font.weight: Font.Medium
                    font.features: { "tnum": 1 }
                }
            }

            MinimizedTray {
                id: minimized
                anchors.verticalCenter: parent.verticalCenter
                s: pill.s
                screenName: pill.screenName
                enabled: hover.live
                visible: count > 0
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                visible: minimized.count > 0
                width: 1
                height: 14 * pill.s
                color: Theme.hair
                opacity: 0.7
            }

            Tray {
                anchors.verticalCenter: parent.verticalCenter
                s: pill.s
                barWindow: pill.barWindow
                enabled: hover.live
            }

            Item {
                id: dndIcon
                anchors.verticalCenter: parent.verticalCenter
                visible: Flags.dnd
                width: 16 * pill.s
                height: 16 * pill.s

                Shape {
                    id: dndShape

                    width: 16
                    height: 16
                    scale: pill.s
                    transformOrigin: Item.TopLeft
                    x: dndShape.boundingRect.width > 0
                       ? dndIcon.width / 2 - (dndShape.boundingRect.x + dndShape.boundingRect.width / 2) * pill.s
                       : (dndIcon.width - 16 * pill.s) / 2
                    y: dndShape.boundingRect.height > 0
                       ? dndIcon.height / 2 - (dndShape.boundingRect.y + dndShape.boundingRect.height / 2) * pill.s
                       : (dndIcon.height - 16 * pill.s) / 2
                    preferredRendererType: Shape.CurveRenderer

                    ShapePath {
                        strokeColor: Theme.vermLit
                        strokeWidth: 1.5
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        joinStyle: ShapePath.RoundJoin
                        startX: 5.2; startY: 12.2
                        PathLine { x: 12.2; y: 12.2 }
                        PathLine { x: 12.2; y: 7.2 }
                        PathCubic {
                            control1X: 12.2; control1Y: 5.4
                            control2X: 11.2; control2Y: 4.0
                            x: 9.5; y: 3.5
                        }
                    }
                    ShapePath {
                        strokeColor: Theme.vermLit
                        strokeWidth: 1.5
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        startX: 6.8; startY: 13.6
                        PathLine { x: 9.2; y: 13.6 }
                    }
                    ShapePath {
                        strokeColor: Theme.vermLit
                        strokeWidth: 1.6
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        startX: 3.2; startY: 2.8
                        PathLine { x: 13.0; y: 13.4 }
                    }
                }
            }

            Row {
                anchors.verticalCenter: parent.verticalCenter
                visible: (pill.wifiDev !== null && pill.wifiOn) || Battery.present
                spacing: 12 * pill.s

                Item {
                    id: wifiIcon
                    anchors.verticalCenter: parent.verticalCenter
                    visible: pill.wifiDev !== null && pill.wifiOn
                    width: 17 * pill.s
                    height: 17 * pill.s

                    WifiGlyph {
                        anchors.centerIn: parent
                        s: pill.s
                        level: pill.wifiLevel
                        on: pill.wifiOn
                    }

                    MouseArea {
                        id: wifiArea
                        anchors.fill: parent
                        anchors.margins: -6 * pill.s
                        hoverEnabled: true
                        enabled: hover.live
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            pill.linkInitialView = "wifi";
                            pill.requestSurface("link");
                        }
                        onContainsMouseChanged: if (containsMouse) pill.soulTarget = "wifi"
                    }
                }

                Item {
                    id: batteryIcon
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Battery.present
                    width: battPct.implicitWidth
                    height: 17 * pill.s

                    Text {
                        id: battPct
                        anchors.centerIn: parent
                        text: Battery.pct + "%"
                        color: Battery.low ? Theme.vermLit : (Battery.charging ? Theme.flameGlow : Theme.subtle)
                        font.family: Theme.font
                        font.pixelSize: 13 * pill.s
                        font.weight: Battery.charging ? Font.DemiBold : Font.Medium
                        font.features: { "tnum": 1 }
                    }

                    MouseArea {
                        id: batteryArea
                        anchors.fill: parent
                        anchors.margins: -6 * pill.s
                        hoverEnabled: true
                        enabled: hover.live
                        cursorShape: Qt.PointingHandCursor
                        onClicked: pill.requestSurface("battery")
                        onContainsMouseChanged: if (containsMouse) pill.soulTarget = "battery"
                    }
                }
            }

            Item {
                id: inboxIcon
                anchors.verticalCenter: parent.verticalCenter
                width: 17 * pill.s
                height: 17 * pill.s

                GlyphIcon {
                    anchors.fill: parent
                    name: "inbox"
                    color: inboxArea.containsMouse ? Theme.cream : Theme.iconDim
                    stroke: 1.7
                }

                Rectangle {
                    visible: Notifs.unread > 0
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.topMargin: -2 * pill.s
                    anchors.rightMargin: -2 * pill.s
                    width: 5 * pill.s
                    height: 5 * pill.s
                    radius: width / 2
                    color: Theme.flameGlow
                }

                MouseArea {
                    id: inboxArea
                    anchors.fill: parent
                    anchors.margins: -6 * pill.s
                    hoverEnabled: true
                    enabled: hover.live
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        pill.linkInitialView = "main";
                        pill.requestSurface("link");
                    }
                    onContainsMouseChanged: if (containsMouse) pill.soulTarget = "inbox"
                }
            }

            Item {
                id: mixerIcon
                anchors.verticalCenter: parent.verticalCenter
                width: 17 * pill.s
                height: 17 * pill.s

                GlyphIcon {
                    anchors.fill: parent
                    name: "mixer"
                    color: mixerArea.containsMouse ? Theme.cream : Theme.iconDim
                    stroke: 1.7
                }

                MouseArea {
                    id: mixerArea
                    anchors.fill: parent
                    anchors.margins: -6 * pill.s
                    hoverEnabled: true
                    enabled: hover.live
                    cursorShape: Qt.PointingHandCursor
                    onClicked: pill.requestSurface("mixer")
                    onContainsMouseChanged: if (containsMouse) pill.soulTarget = "mixer"
                }
            }

            Item {
                id: sysmonIcon
                anchors.verticalCenter: parent.verticalCenter
                width: 17 * pill.s
                height: 17 * pill.s

                GlyphIcon {
                    anchors.fill: parent
                    name: "monitor"
                    color: sysmonArea.containsMouse ? Theme.cream : Theme.iconDim
                    stroke: 1.7
                }

                MouseArea {
                    id: sysmonArea
                    anchors.fill: parent
                    anchors.margins: -6 * pill.s
                    hoverEnabled: true
                    enabled: hover.live
                    cursorShape: Qt.PointingHandCursor
                    onClicked: pill.requestSurface("sysmon")
                    onContainsMouseChanged: if (containsMouse) pill.soulTarget = "sysmon"
                }
            }

            Item {
                id: recorderIcon
                anchors.verticalCenter: parent.verticalCenter
                width: 17 * pill.s
                height: 17 * pill.s

                GlyphIcon {
                    anchors.fill: parent
                    visible: !ScreenRec.recording
                    name: "video"
                    color: recorderArea.containsMouse ? Theme.cream : Theme.iconDim
                    stroke: 1.7
                }

                Rectangle {
                    anchors.centerIn: parent
                    visible: ScreenRec.recording
                    width: 12 * pill.s
                    height: 12 * pill.s
                    radius: width / 2
                    color: Theme.verm
                    SequentialAnimation on opacity {
                        running: ScreenRec.recording
                        loops: Animation.Infinite
                        NumberAnimation { to: 0.4; duration: 500; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 1; duration: 500; easing.type: Easing.InOutSine }
                    }
                }

                MouseArea {
                    id: recorderArea
                    anchors.fill: parent
                    anchors.margins: -6 * pill.s
                    hoverEnabled: true
                    enabled: hover.live
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: (e) => {
                        if (e.button === Qt.RightButton) {
                            if (ScreenRec.recording)
                                ScreenRec.stop();
                            return;
                        }
                        pill.requestSurface("recorder");
                    }
                    onDoubleClicked: (e) => {
                        if (e.button === Qt.LeftButton && ScreenRec.recording)
                            ScreenRec.stop();
                    }
                    onContainsMouseChanged: if (containsMouse) pill.soulTarget = "recorder"
                }
            }

            Item {
                id: micIcon
                anchors.verticalCenter: parent.verticalCenter
                width: 17 * pill.s
                height: 17 * pill.s

                GlyphIcon {
                    anchors.fill: parent
                    name: "mic"
                    color: QsServices.Privacy.micActive ? Theme.verm : Theme.iconDim
                    stroke: 1.7
                }

                Rectangle {
                    anchors.centerIn: parent
                    visible: QsServices.Privacy.micActive
                    width: 12 * pill.s
                    height: 12 * pill.s
                    radius: width / 2
                    color: Theme.verm
                    SequentialAnimation on opacity {
                        running: QsServices.Privacy.micActive
                        loops: Animation.Infinite
                        NumberAnimation { to: 0.4; duration: 500; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 1; duration: 500; easing.type: Easing.InOutSine }
                    }
                }
            }

            Item {
                id: settingsIcon
                anchors.verticalCenter: parent.verticalCenter
                width: 17 * pill.s
                height: 17 * pill.s

                GlyphIcon {
                    anchors.fill: parent
                    name: "cog"
                    color: settingsArea.containsMouse ? Theme.cream : Theme.iconDim
                    stroke: 1.6
                }

                MouseArea {
                    id: settingsArea
                    anchors.fill: parent
                    anchors.margins: -6 * pill.s
                    hoverEnabled: true
                    enabled: hover.live
                    cursorShape: Qt.PointingHandCursor
                    onClicked: pill.requestSurface("settings")
                    onContainsMouseChanged: if (containsMouse) pill.soulTarget = "settings"
                }
            }

            Item {
                id: powerIcon
                anchors.verticalCenter: parent.verticalCenter
                width: 17 * pill.s
                height: 17 * pill.s

                GlyphIcon {
                    anchors.fill: parent
                    name: "shutdown"
                    color: powerArea.containsMouse ? Theme.cream : Theme.iconDim
                    stroke: 1.7
                }

                MouseArea {
                    id: powerArea
                    anchors.fill: parent
                    anchors.margins: -6 * pill.s
                    hoverEnabled: true
                    enabled: hover.live
                    cursorShape: Qt.PointingHandCursor
                    onClicked: pill.requestSurface("power")
                    onContainsMouseChanged: if (containsMouse) pill.soulTarget = "power"
                }
            }
        }
    }
}
