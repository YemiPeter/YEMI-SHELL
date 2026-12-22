// From liquid-glass by sudarshanmg (MIT), quickshell/components/ChromeEdge.qml @ e1dffd3; see qi/NOTICE.
// YEMI-Shell: the lit glass edge on the Mac style's panels (Flags.qiGlassEdge). A thin rim lit by
// one light (blue, white, warm, like a prism) with soft bands at the corner it faces. At rest it
// glows faintly toward the top left; on hover the light turns toward the pointer and follows it,
// and a press sends a glint once around the rim. Changed from the original: the theme hooks
// (Material3) are replaced by Flags and an explicit `dark`; no occluders.
//
// Stacks above the panel's content but takes no input: its hover and press trackers sit on the
// panel it decorates (its parent), so the panel's own buttons still get their hover.
import QtQuick
import "../../../singletons" as QsSingletons

Item {
    id: root
    anchors.fill: parent
    z: 1000
    visible: active && QsSingletons.Flags.qiGlassEdge && width > 4 && height > 4

    // Off where the box draws its own look (e.g. an unthemed window).
    property bool active: true
    property real radius: 0
    property bool dark: true
    property vector4d radii: Qt.vector4d(radius, radius, radius, radius)
    // Brightness at rest and on hover; big panels stay gentler than small controls.
    property real restIntensity: 0.35
    property real hoverIntensity: 0.8 * Math.max(0.3, Math.min(1, 70 / Math.max(1, Math.min(width, height))))
    // Corner band depth: 0.45 for controls, up to 1 for panels.
    property real bandScale: Math.min(1, Math.max(0.45, Math.min(width, height) / 160))

    readonly property bool hovered: _hover ? _hover.hovered : false
    property HoverHandler _hover: null
    property PointHandler _press: null
    Component.onCompleted: {
        if (!root.parent) return
        _hover = Qt.createQmlObject('import QtQuick; HoverHandler { blocking: false }', root.parent, "EdgeLightHover")
        _press = Qt.createQmlObject('import QtQuick; PointHandler {}', root.parent, "EdgeLightPress")
    }
    Component.onDestruction: {
        if (_hover) _hover.destroy()
        if (_press) _press.destroy()
    }
    Connections {
        target: root._hover
        enabled: root.visible
        function onPointChanged() { if (root._hover.hovered) root._aim(root._hover.point.position.x, root._hover.point.position.y) }
        function onHoveredChanged() { if (!root._hover.hovered) root._aimAngle(root._rest) }
    }
    Connections {
        target: root._press
        enabled: root.visible
        function onActiveChanged() {
            if (root._press.active) {
                root._target += 2 * Math.PI
                root.angle = root._target
            }
        }
    }

    readonly property real _rest: -Math.PI / 4
    property real _target: _rest
    property real angle: _rest
    Behavior on angle { SpringAnimation { spring: 3.4; damping: 0.3; epsilon: 0.002 } }

    // Turn the light toward a point the short way round, so it never spins the long way.
    function _aimAngle(a) {
        let d = (a - _target) % (2 * Math.PI)
        if (d > Math.PI) d -= 2 * Math.PI
        if (d < -Math.PI) d += 2 * Math.PI
        _target += d
        angle = _target
    }
    function _aim(x, y) { _aimAngle(Math.atan2(x - width / 2, -(y - height / 2))) }

    ShaderEffect {
        anchors.fill: parent
        anchors.margins: -10
        visible: intensity > 0.005
        fragmentShader: Qt.resolvedUrl("chromeedge.frag.qsb")
        property vector2d itemSize: Qt.vector2d(width, height)
        property vector2d rectPos: Qt.vector2d(10, 10)
        property vector2d rectSize: Qt.vector2d(root.width, root.height)
        property vector4d radii: root.radii
        property real edgeOffset: -0.75
        property real bandScale: root.bandScale
        property real angle: root.angle
        property real echo: 0
        // Light appearance: the same light, gentler and with no bloom outside (white on white glares).
        property real bloomOut: root.dark ? 1 : 0
        property real intensity: (root.hovered ? root.hoverIntensity : root.restIntensity) * (root.dark ? 1 : 0.6)
        Behavior on intensity { NumberAnimation { duration: 420; easing.type: Easing.OutCubic } }
        property vector4d occ0: Qt.vector4d(0, 0, 0, 0)
        property vector4d occ1: Qt.vector4d(0, 0, 0, 0)
        property vector4d occ2: Qt.vector4d(0, 0, 0, 0)
        property vector4d occ3: Qt.vector4d(0, 0, 0, 0)
    }
}
