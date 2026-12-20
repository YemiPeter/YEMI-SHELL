pragma Singleton
// From Quickintosh (GPL-3.0-or-later), rosa/services/Dnd.qml @ assembled; see qi/NOTICE.
import Quickshell
import qs.qi.ui.topbar.statusarea.notifcenter as Native
Singleton {
 readonly property bool active: Native.NotifService.dndEnabled
 function toggle() { Native.NotifService.dndEnabled = !Native.NotifService.dndEnabled }
 function sync() {}
}
