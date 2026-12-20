// From Quickintosh (GPL-3.0-or-later), tahoedock/DockDrag.qml @ assembled; see qi/NOTICE.
import qs.qi.file_drag
pragma Singleton
import QtQuick
import Quickshell
Singleton {
 readonly property bool desktopDragging:FileDragState.busy && FileDragState.origin==="desktop"
 readonly property bool stackDragging:FileDragState.busy && FileDragState.origin==="stack"
}
