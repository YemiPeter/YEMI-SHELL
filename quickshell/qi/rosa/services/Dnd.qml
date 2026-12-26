pragma Singleton
// From Quickintosh (GPL-3.0-or-later), rosa/services/Dnd.qml @ assembled; see qi/NOTICE.
import QtQuick
import Quickshell
import qs.qi.ui.topbar.statusarea.notifcenter as Native
Singleton {
 readonly property bool active: Native.NotifService.dndEnabled
 function toggle() { Native.NotifService.dndEnabled = !Native.NotifService.dndEnabled }
 function sync() {}
 // YEMI-Shell: resting (what the resting island shows; preview(n) pretends for 20 seconds)
 property int pretend: -1
 readonly property bool resting: active || pretend >= 0
 readonly property int held: pretend >= 0 ? pretend : Native.NotifService.held.length
 function preview(n) { pretend = n >= 0 ? n : -1; if (pretend >= 0) previewEnd.restart(); return pretend }
 function turnOff() { if (pretend >= 0) pretend = -1; else Native.NotifService.dndEnabled = false }
 property Timer previewEnd: Timer { interval: 20000; onTriggered: pretend = -1 }
}
