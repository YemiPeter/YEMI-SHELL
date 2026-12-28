import QtQuick
import Quickshell
import Quickshell.Wayland
import "services"

// The window of the full-screen launcher of the island and Mac styles (Super+Space; the owner's pictures, docs/LAUNCHER.md)
// and of the island style's wallpaper picker (Super+W). One window, one page at a time (LauncherState.pane), no Tab between
// them. What is in it: LauncherView.qml.
PanelWindow {
    id: root

    required property var modelData
    property alias walls: view.walls
    property alias motion: view.motion
    screen: modelData
    visible: view.shown

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    // Own name so Hyprland can blur it and swap its bounce+slide layer
    // animation for a plain fade (hypr/modules/shell-layers.lua).
    WlrLayershell.namespace: "quickshell:launcher"
    WlrLayershell.keyboardFocus: view.wanted ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    LauncherView {
        id: view
        anchors.fill: parent
        wanted: LauncherState.shown && (LauncherState.screenName === "" || LauncherState.screenName === root.modelData.name)
    }
}
