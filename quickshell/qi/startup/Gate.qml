pragma Singleton
// From Quickintosh (GPL-3.0-or-later), startup/Gate.qml @ assembled-from-e73d11fadafc; see qi/NOTICE.
import QtQuick
import Quickshell
Singleton {
    property bool pending: Quickshell.env("YEMI_SHELL_RESTART_PID") === String(Quickshell.processId)
}
