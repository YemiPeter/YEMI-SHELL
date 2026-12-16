pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "Singletons"
import "../common"

/**
 * Standalone pre-roll countdown toast. Shown at the pill top on the focused
 * monitor when the central countdown runs and the recorder surface is closed
 * (mode "quickCount"): a big flame-glow numeral over a small "GET READY" label.
 * Tapping cancels. The surface's own in-bar countdown covers the surface case.
 */
Item {
    id: quickCount
    required property var pill
    anchors.fill: parent
    enabled: pill.mode === "quickCount"
    opacity: pill.mode === "quickCount" ? Math.pow(pill.morphCloseness, 1.3) : 0
    visible: opacity > 0.01
    Behavior on opacity {
        NumberAnimation { duration: Motion.standard; easing.type: Motion.easeStandard }
    }

    Column {
        anchors.centerIn: parent
        spacing: 1 * pill.s

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: ScreenRec.countdown
            color: Theme.flameGlow
            font.family: Theme.font
            font.pixelSize: 28 * pill.s
            font.weight: Font.ExtraBold
            font.features: { "tnum": 1 }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "GET READY"
            color: Theme.dim
            font.family: Theme.font
            font.pixelSize: 8.5 * pill.s
            font.weight: Font.Bold
            font.capitalization: Font.AllUppercase
            font.letterSpacing: 1.6 * pill.s
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: ScreenRec.cancel()
    }
}
