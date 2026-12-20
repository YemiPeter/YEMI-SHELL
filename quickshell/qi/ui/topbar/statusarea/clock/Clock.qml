// From Quickintosh (GPL-3.0-or-later), ui/topbar/statusarea/clock/Clock.qml @ assembled; see qi/NOTICE.
import Quickshell
import QtQuick
import qs.qi.services
Item{
 id:root
 property color color:TopBarStyle.colorFor(QsWindow.window ? QsWindow.window.screen:null,"right")
 implicitWidth:label.implicitWidth
 implicitHeight:24
 SystemClock{id:clock;precision:SystemClock.Seconds}
 Text{
  id:label;anchors.verticalCenter:parent.verticalCenter
  text:I18n.date(clock.date,ShellConfig.options.topbar.clockTextVisible ? ShellConfig.options.topbar.clockFormat:'HH:mm')
  color:root.color;font.family:'SF Pro Text';font.pixelSize:13;font.weight:Font.DemiBold
  renderType:Text.NativeRendering
 }
}
