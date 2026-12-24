// YEMI-Shell: E, the side pill (owner's pick, 2026-12-24). When the volume or brightness is changed on
// the island itself (the music card's volume line...), the island stays as it is and a tall pill slides
// in at the right edge of the screen: it fills from the bottom in the wallpaper's colour, the percentage
// at the top, the icon at the bottom. It goes away 1.4 s after the last change and takes no clicks.
// Fed by services/VolumeOrigin.qml (side()).
import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../../services" as QsServices

Scope {
    id: root
    property bool enabled: true
    property bool showing: false
    readonly property var origin: QsServices.VolumeOrigin

    Connections {
        target: root.origin
        function onSidePulseChanged() {
            if (!root.enabled) return;
            root.showing = true;
            life.restart();
        }
    }
    Timer { id: life; interval: 1400; onTriggered: root.showing = false }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            visible: root.showing || pill.opacity > 0.01
            color: "transparent"
            WlrLayershell.namespace: "yemi-side-pill"
            WlrLayershell.layer: WlrLayer.Overlay
            exclusionMode: ExclusionMode.Ignore
            anchors.right: true
            implicitWidth: 76; implicitHeight: 230
            mask: Region {}

            SidePillFace {
                id: pill
                objectName: "notchSidePill"
                anchors.verticalCenter: parent.verticalCenter
                x: root.showing ? parent.width - width - 16 : parent.width + 4
                opacity: root.showing ? 1 : 0
                Behavior on x { NumberAnimation { duration: 320; easing.type: root.showing ? Easing.OutBack : Easing.InCubic; easing.overshoot: 0.8 } }
                Behavior on opacity { NumberAnimation { duration: 220 } }
                channel: root.origin.sideChannel
                value: root.origin.sideValue
                muted: root.origin.sideMuted
            }
        }
    }
}
