pragma Singleton
// YEMI-Shell bridge (not imported): Quickintosh's NightShift API on top of the
// shell's own night light (services/Hyprsunset.qml), so only one hyprsunset is
// ever started and the pill and the island show the same state. The warmth is
// remembered in the island settings (session.nightTemperature), as upstream.
import QtQuick
import Quickshell
import "../../services" as QsServices

Singleton {
    id: root

    readonly property int minTemperature: QsServices.Hyprsunset.minTemperature
    readonly property int maxTemperature: QsServices.Hyprsunset.maxTemperature
    readonly property bool enabled: QsServices.Hyprsunset.enabled || QsServices.Hyprsunset.requested
    readonly property int temperature: QsServices.Hyprsunset.temperature
    readonly property bool available: true
    readonly property bool restarting: false

    function scheduledAt(now, start, end) {
        if (start === end) return false
        return start < end ? now >= start && now < end : now >= start || now < end
    }
    function toggle() { QsServices.Hyprsunset.setEnabled(!root.enabled) }
    function setTemperature(value) {
        QsServices.Hyprsunset.setTemperature(value)
        if (ShellConfig.ready) ShellConfig.options.session.nightTemperature = QsServices.Hyprsunset.temperature
    }
    function _restore() {
        if (ShellConfig.ready) QsServices.Hyprsunset.setTemperature(ShellConfig.options.session.nightTemperature)
    }
    Component.onCompleted: root._restore()
    Connections { target: ShellConfig; function onReadyChanged() { root._restore() } }
}
