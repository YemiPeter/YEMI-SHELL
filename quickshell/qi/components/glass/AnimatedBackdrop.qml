// From Quickintosh (GPL-3.0-or-later), components/glass/AnimatedBackdrop.qml @ assembled-from-e73d11fadafc; see qi/NOTICE.
import QtQuick
import QtMultimedia
import Quickintosh.Render
import qs.qi.services
import qs.qi.components.glass
Item {
 id:root
 property string path:''
 property bool playing:false
 readonly property var sharedSink:GlassWallpaper.videoSinks[path] || null
 readonly property bool hasFrame:relay.hasFrame
 VideoOutput { id:video;anchors.fill:parent;fillMode:VideoOutput.PreserveAspectCrop }
 VideoFrameRelay { id:relay;source:root.sharedSink;destination:video.videoSink }
}
