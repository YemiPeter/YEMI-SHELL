// YEMI-Shell bridge for Quickintosh's WindowControls (the traffic lights). Theirs minimizes and
// maximizes through their own Hyprland window manager and a window-state helper YEMI-Shell does
// not run, so only closing is kept: red closes, yellow and green show as inactive. The functions
// the Settings window calls (restore, minimize, focusWindow) are kept and do nothing.
import QtQuick
import QtQuick.Controls.Basic

Row {
    id: root
    property var window: null
    property bool showMaximize: true
    property real buttonSize: 13
    spacing: 8
    readonly property bool hovered: close.hovered
    signal closeRequested()

    function restore() { return false }
    function minimize() {}
    function focusWindow() {}

    component Light: AbstractButton {
        id: light
        property color tint
        width: root.buttonSize
        height: root.buttonSize
        hoverEnabled: enabled
        background: Rectangle {
            radius: width / 2
            color: light.enabled ? light.tint : "#4d808080"
            border.width: 1
            border.color: Qt.darker(color, 1.25)
        }
        contentItem: Text {
            text: light.text
            visible: light.hovered
            color: "#80000000"
            font.pixelSize: root.buttonSize - 3
            font.weight: Font.Bold
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }

    Light {
        id: close
        objectName: "windowControlsClose"
        tint: "#ff5f57"
        text: "×"
        Accessible.name: qsTr("Close")
        onClicked: root.closeRequested()
    }
    Light { tint: "#febc2e"; enabled: false; Accessible.name: qsTr("Minimize (not available)") }
    Light { tint: "#28c840"; enabled: false; visible: root.showMaximize; Accessible.name: qsTr("Zoom (not available)") }
}
