import QtQuick

/**
 * Hover-select for a window tile/row/chip, gated on real pointer movement.
 * The first hover sample of each open only primes the shared baseline: a layer
 * surface mapped under a parked cursor gets a synthesised enter at the pointer
 * position, and that must never steal the keyboard selection. Only a sample at
 * a different position (a real move) sets `switcher.currentIndex = slot`.
 */
HoverHandler {
    required property var switcher
    required property int slot

    onPointChanged: {
        if (!hovered)
            return
        var sp = point.scenePosition
        if (!switcher.pointerPrimed) {
            switcher.lastPointer = Qt.point(sp.x, sp.y)
            switcher.pointerPrimed = true
            return
        }
        if (sp.x !== switcher.lastPointer.x || sp.y !== switcher.lastPointer.y) {
            switcher.lastPointer = Qt.point(sp.x, sp.y)
            switcher.currentIndex = slot
        }
    }
}
