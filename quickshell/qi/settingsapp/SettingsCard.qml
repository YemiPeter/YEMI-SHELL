// From Quickintosh (GPL-3.0-or-later), settingsapp/SettingsCard.qml @ assembled; see qi/NOTICE.
import QtQuick
import QtQuick.Layouts
import qs.qi.services
import "../../singletons" as QsSingletons
import "../../look" as LookParts
ColumnLayout{
 id:root
 property string title:I18n.tr('')
 property string footer:''
 property bool illustrated:false
 property bool compactPreview:false
 default property alias rows:column.data
 function separators(){return column.children.filter(i=>i.visible && i.height>=40 && i.toString().indexOf('QQuickRepeater')<0)}

 Layout.fillWidth:true;spacing:8
 Text{Layout.fillWidth:true;Layout.leftMargin:4;text:I18n.tr(root.title);visible:!!text;font.family:'SF Pro Text';font.pixelSize:root.illustrated ? 13:12;font.weight:Font.DemiBold;color:root.illustrated ? Theme.textPrimary:Theme.textSecondary}
 Rectangle{
  Layout.fillWidth:true;implicitHeight:column.implicitHeight+(root.compactPreview ? 0:20);radius:QsSingletons.Look.radius.card
  color:'transparent';border.width:SettingsPreferences.accessibility.increaseContrast ? 2:0;border.color:Theme.textSecondary /* YEMI-Shell: look A, a lifted card */
  LookParts.Card{anchors.fill:parent;z:-1;radius:QsSingletons.Look.radius.card}
  Repeater{
   model:root.separators().slice(0,-1).filter(item=>!item.suppressSeparatorAfter)
   delegate:Rectangle{
    required property var modelData
    x:root.illustrated ? 54:16;y:column.y+modelData.y+modelData.height+Math.floor(column.spacing/2);width:parent.width-x-16;height:1
    color:QsSingletons.Look.line
   }
  }
  ColumnLayout{id:column;anchors{left:parent.left;right:parent.right;top:parent.top;topMargin:root.compactPreview ? 0:10;leftMargin:root.compactPreview ? 0:18;rightMargin:root.compactPreview ? 0:18}spacing:root.illustrated ? 6:8}
 }
}
