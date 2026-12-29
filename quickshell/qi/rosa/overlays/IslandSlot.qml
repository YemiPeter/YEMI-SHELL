// From Quickintosh (GPL-3.0-or-later), rosa/overlays/IslandSlot.qml @ assembled; see qi/NOTICE.
import QtQuick
import Quickshell
import Quickshell.Widgets
import "../../island-shelf"
import qs.qi.services
Item{
 id:slot
 property string kind:''
 property color tint:'white'
 property real size:28
 property bool live:true
 property string taskGlyph:''
 property string result:''
 property string icon:''
 property real load:0
 property real progress:-1
 property var context:({})
 width:size;height:size
 // YEMI-Shell: no stray bell: what it shows stays while the circle leaves; an app that opens shows its own icon
 property string shown:''
 property string app:''
 function hold(){if(kind)shown=kind;if(icon)app=icon}
 onKindChanged:hold()
 onIconChanged:hold()
 Component.onCompleted:hold()
 IconImage{id:appIcon;objectName:'slotApp';anchors.centerIn:parent;width:Math.round(slot.size*.78);height:width;visible:slot.shown==='launch' && slot.result!=='bad' && status===Image.Ready
  source:!slot.app ? '':slot.app.startsWith('/') ? 'file://'+slot.app:Quickshell.iconPath(slot.app,true)}
 ActivityData{id:eventData;kind:slot.shown;fraction:slot.progress;context:Object.assign({result:slot.result,progress:slot.progress},slot.context);label:slot.result==='ok' ? I18n.tr('Completed'):''}
 ActivitySurface{anchors.fill:parent;visible:slot.shown!=='sys' && !appIcon.visible;presentation:'satellite';activity:eventData.value}
 Loader{anchors.fill:parent;active:slot.kind==='sys';sourceComponent:Component{LegacyActivitySlot{kind:slot.kind;tint:slot.tint;size:slot.size;live:slot.live;load:slot.load}}}
}
