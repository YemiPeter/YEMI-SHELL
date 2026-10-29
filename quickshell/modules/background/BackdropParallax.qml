import QtQuick
import qs.compositor
import "../../singletons" as QsSingletons

Item {
    id: root

    required property var monitorScreen

    readonly property bool parallaxOn: QsSingletons.Flags.parallaxEnable
    readonly property real parallaxScale: root.parallaxOn ? QsSingletons.Flags.parallaxZoom : 1.0

    readonly property real maxShift: root.parallaxScale > 1
        ? (root.parallaxScale - 1) / 2 * 0.9 * root.width
        : 0
    readonly property real parallaxStep: root.maxShift * QsSingletons.Flags.parallaxStrength

    property int wsId: 1

    readonly property real shift: root.parallaxOn ? Math.min(
        Math.max((root.wsId - 1) * root.parallaxStep, 0),
        root.maxShift
    ) : 0

    function updateWsId(): void {
        const m = Compositor.monitorFor(root.monitorScreen)
        const id = (m && m.activeWorkspace) ? m.activeWorkspace.id : 1
        if (id !== root.wsId)
            root.wsId = id
    }

    property real containerX: -root.shift
    Behavior on containerX { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }

    onShiftChanged: root.containerX = -root.shift

    anchors.fill: parent

    Component.onCompleted: root.updateWsId()

    Connections {
        target: Compositor
        function onMonitorsChanged() { root.updateWsId() }
    }
}
