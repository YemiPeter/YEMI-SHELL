// YEMI-Shell (not imported): hosts Quickintosh's notch (qi/ui/topbar/notch) in
// a top strip of its own, one per screen, until their menu bar comes in
// (docs/QUICKINTOSH-IMPORT.md, phase 6). The notch block follows their
// ui/topbar/TopBar.qml: same sizes, radii, motion curves and fade loaders.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.qi.services
import qs.qi.ui.topbar.notch

PanelWindow {
    id: win

    required property var modelData
    screen: modelData

    // The strip the notch sits in (their menu bar height); windows keep clear of it.
    readonly property int barHeight: 32
    readonly property int themeMargin: 12

    anchors { top: true; left: true; right: true }
    implicitHeight: 320
    color: "transparent"
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: barHeight
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "quickshell:notch"
    WlrLayershell.keyboardFocus: NotchState.expanded ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    // Only the notch takes the pointer; the rest of the strip passes through.
    mask: Region { item: notch }

    // Click anywhere else closes it (as in their shell).
    HyprlandFocusGrab {
        active: NotchState.expanded
        windows: [win]
        onCleared: NotchState.close()
    }

    readonly property real zoneLeft: themeMargin
    readonly property real zoneRight: width - themeMargin
    Binding { target: NotchState; property: "topbarZoneWidth"; value: win.zoneRight - win.zoneLeft }

    readonly property bool notchPeek: NotchState.visualState === "peek"
    readonly property bool notchExpanded: NotchState.expanded
    readonly property bool notchDashboard: notchExpanded && !NotchState.hasUrgentActivity

    // 1400, not their 1200: the media card (404) is wider than their media module (196).
    readonly property real targetWidth: notchDashboard ? Math.min(1400, width - 2 * themeMargin)
                                       : notchExpanded ? 440
                                       : notchPeek ? Math.min(260, zoneRight - zoneLeft - 24)
                                       : NotchState.primaryKind === "media" ? 156 : 130
    readonly property real targetHeight: notchDashboard ? 270 : notchExpanded ? 300 : notchPeek ? 40 : 26
    readonly property real targetRadius: notchExpanded ? 26 : notchPeek ? 20 : 13

    Rectangle {
        id: notch
        objectName: "qiNotch"
        x: (win.width - width) / 2
        y: (win.barHeight - 26) / 2
        width: win.targetWidth
        height: win.targetHeight
        radius: win.targetRadius
        color: "#0A0A0A"
        clip: true

        Behavior on width  { NumberAnimation { duration: ShellMotion.spatial(); easing.type: Easing.BezierSpline; easing.bezierCurve: ShellMotion.spatialCurve } }
        Behavior on height { NumberAnimation { duration: ShellMotion.spatial(); easing.type: Easing.BezierSpline; easing.bezierCurve: ShellMotion.spatialCurve } }
        Behavior on radius { NumberAnimation { duration: ShellMotion.spatial(); easing.type: Easing.BezierSpline; easing.bezierCurve: ShellMotion.spatialCurve } }

        FadeLoader {
            anchors.fill: parent
            anchors.margins: 4
            shouldBeActive: !win.notchExpanded
            fadeDuration: ShellMotion.effects()
            fadeCurve: ShellMotion.effectsCurve
            enterDelay: ShellMotion.spatial(0.4)
            sourceComponent: NotchPill { peek: win.notchPeek }
        }
        FadeLoader {
            width: win.targetWidth - 32
            height: win.targetHeight - 32
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: 16
            shouldBeActive: win.notchExpanded
            fadeDuration: ShellMotion.effects()
            fadeCurve: ShellMotion.effectsCurve
            enterDelay: ShellMotion.spatial(0.3)
            sourceComponent: NotchExpandedContent {}
        }
        MouseArea {
            anchors.fill: parent
            enabled: !win.notchExpanded
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: NotchState.setHovered(true)
            onExited: NotchState.setHovered(false)
            onClicked: NotchState.toggleExpanded()
        }
    }

    // From their TopBar.qml: a loader that fades its content in after a delay.
    component FadeLoader: Loader {
        id: fl
        property bool shouldBeActive: false
        property int fadeDuration: 200
        property int enterDelay: 0
        property var fadeCurve: [0.34, 0.8, 0.34, 1, 1, 1]
        active: false
        opacity: 0
        states: State {
            name: "active"
            when: fl.shouldBeActive
            PropertyChanges { fl.opacity: 1; fl.active: true }
        }
        transitions: [
            Transition {
                from: ""; to: "active"
                SequentialAnimation {
                    PropertyAction { property: "active" }
                    NumberAnimation { property: "opacity"; from: 0; to: 0; duration: fl.enterDelay }
                    NumberAnimation { property: "opacity"; to: 1; duration: fl.fadeDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: fl.fadeCurve }
                }
            },
            Transition {
                from: "active"; to: ""
                SequentialAnimation {
                    NumberAnimation { property: "opacity"; to: 0; duration: fl.fadeDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: fl.fadeCurve }
                    PropertyAction { property: "active" }
                }
            }
        ]
    }
}
