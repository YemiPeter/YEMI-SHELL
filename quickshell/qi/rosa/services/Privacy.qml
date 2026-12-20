pragma Singleton
// From Quickintosh (GPL-3.0-or-later), rosa/services/Privacy.qml @ assembled; see qi/NOTICE.
import QtQuick
import Quickshell
import qs.qi.services as Native
Singleton {
 property bool watching: false
 readonly property bool audio: Native.MediaCaptureState.audioActive
 readonly property bool screen: Native.MediaCaptureState.screenActive
 readonly property color indicatorColor: Native.MediaCaptureState.indicatorColor
 readonly property bool active: Native.MediaCaptureState.islandActive
 readonly property bool mic: Native.MediaCaptureState.micActive
 readonly property bool camera: Native.MediaCaptureState.cameraActive
}
