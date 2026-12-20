// From Quickintosh (GPL-3.0-or-later), settingsapp/CloudProviderIcon.qml @ assembled; see qi/NOTICE.
import QtQuick
import Quickshell
Image {
 property string icon:'folder-cloud'
 source:(Quickshell.shellDir + "/qi")+'/assets/icons_desktop/MacTahoe-dark/places/scalable/'+icon+'.svg'
 sourceSize:Qt.size(64,64)
 fillMode:Image.PreserveAspectFit
 smooth:true
 Accessible.ignored:true
}
