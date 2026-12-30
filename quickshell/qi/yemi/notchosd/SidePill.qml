// YEMI-Shell: the bar at the right edge of the screen (owner, 2026-12-24; its drawing 2026-12-30: SideFace.qml). When the volume or brightness is
// changed on the island itself, or while the island is held open, the island stays as it is and this slides in; it goes away 1.4 s after the
// last change and takes no clicks. Fed by services/VolumeOrigin.qml (side()).
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.qi.services as NativeSettings
import "../../../services" as QsServices

Scope {
    id: root
    property bool enabled: true
    property bool showing: false
    readonly property var origin: QsServices.VolumeOrigin
    readonly property bool still: NativeSettings.ShellMotion.motionScale === 0

    Connections {
        target: root.origin
        function onSidePulseChanged() {
            if (!root.enabled) return;
            root.showing = true;
            life.restart();
        }
    }
    Timer { id: life; interval: 1400; onTriggered: root.showing = false }

    readonly property var windows: screens.instances      // for the test
    Variants {
        id: screens
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            visible: root.showing || face.opacity > 0.01
            color: "transparent"
            WlrLayershell.namespace: "yemi-side-pill"
            WlrLayershell.layer: WlrLayer.Overlay
            exclusionMode: ExclusionMode.Ignore
            anchors.right: true
            implicitWidth: Math.ceil(face.width) + 40; implicitHeight: face.height + 50
            mask: Region {}

            readonly property alias face: face
            SideFace {
                id: face
                anchors.verticalCenter: parent.verticalCenter
                x: root.showing ? parent.width - width - 20 : parent.width + 4
                opacity: root.showing ? 1 : 0
                Behavior on x { enabled: !root.still; NumberAnimation { duration: 320; easing.type: root.showing ? Easing.OutCubic : Easing.InCubic } }
                Behavior on opacity { enabled: !root.still; NumberAnimation { duration: 220 } }
                still: root.still
                shown: win.visible
                channel: root.origin.sideChannel
                value: root.origin.sideValue
                muted: root.origin.sideMuted
            }
        }
    }
}
