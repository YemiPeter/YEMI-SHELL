// From Quickintosh (GPL-3.0-or-later), components/GalleryPngIcon.qml @ assembled; see qi/NOTICE.
import QtQuick
import QtQuick.Window
import QtQuick.Effects
import Quickshell
import qs.qi.services
Item {
 id:root
 property string iconName:'settings'
 property int size:20
 property color foreground:Theme.textPrimary
 property bool colored:false
 width:size;height:size
 Accessible.ignored:true
 Image{
  objectName:'gallery-png-icon'
  anchors.fill:parent
  source:(Quickshell.shellDir + "/qi")+'/assets/control-gallery/'+root.iconName+'.png'
  sourceSize:Qt.size(Math.max(1,Math.ceil(width*Screen.devicePixelRatio)),Math.max(1,Math.ceil(height*Screen.devicePixelRatio)))
  fillMode:Image.PreserveAspectFit;smooth:true;mipmap:false
  layer.enabled:!root.colored
  layer.textureSize:Qt.size(Math.max(1,Math.ceil(width*Screen.devicePixelRatio)),Math.max(1,Math.ceil(height*Screen.devicePixelRatio)))
  layer.effect:MultiEffect{colorization:1;colorizationColor:root.foreground}
 }
}
