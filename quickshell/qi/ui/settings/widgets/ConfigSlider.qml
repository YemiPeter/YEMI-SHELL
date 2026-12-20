// From Quickintosh (GPL-3.0-or-later), ui/settings/widgets/ConfigSlider.qml @ assembled; see qi/NOTICE.
import QtQuick
import QtQuick.Layouts
import qs.qi.settingsapp
import qs.qi.services
Item{
 id:root
 property string text:I18n.tr('')
 property real value:0
 property real from:0
 property real to:1
 property string valueSuffix:''
 property int decimals:0
 signal moved(real value)
 Layout.fillWidth:true;implicitHeight:control.implicitHeight
 SettingsRow{
  id:control;anchors.fill:parent;label:root.text;kind:'slider';separator:true
  value:root.value.toFixed(root.decimals)+root.valueSuffix
  number:root.value;minimum:root.from;maximum:root.to;step:Math.pow(10,-root.decimals)
  onCommitted:value=>{root.value=value;root.moved(value)}
 }
}
