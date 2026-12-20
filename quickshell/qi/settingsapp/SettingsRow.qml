// From Quickintosh (GPL-3.0-or-later), settingsapp/SettingsRow.qml @ assembled; see qi/NOTICE.
import QtQuick
import Quickshell
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtQuick.Controls.impl as ControlsImpl
import qs.qi.components
import qs.qi.services
Item{
 id:root
 property bool groupSeparator:false
 property int iconIndex:-1
 property string routeIcon:''
 property string label:I18n.tr('')
 property string description:I18n.tr('')
 property string value:''
 property bool liveVolume:false
 property bool livePercentage:false
 property string valueIdentity:''
 property int maximumLength:32767
 property string kind:'info'
 property bool checked:false
 property bool separator:true
 property bool available:true
 property var choices:[]
 property int selection:0
 property real number:0
 property real minimum:0
 property real maximum:1
 property real step:0.01
 property bool resetVisible:false
 property bool resetEnabled:false
 signal resetRequested()
 property string buttonText:I18n.tr('Open…')
 property string secondaryButtonText:''
 signal secondaryActivated()
 signal activated()
 signal toggled(bool value)
 signal picked(int index)
 signal edited(string value)
 signal committed(real value)
 Layout.fillWidth:true
 implicitHeight:Math.max(description ? 56:40,labels.implicitHeight+14)
 activeFocusOnTab:available && kind==='navigate'
 Keys.onReturnPressed:if(available && kind==='navigate')activated()
 Keys.onSpacePressed:if(available && kind==='navigate')activated()
 Rectangle{
  anchors.fill:parent;radius:7;color:'transparent'
  border.width:root.activeFocus ? 2:0;border.color:Theme.accent
 }
 opacity:available ? 1:0.5
 Accessible.name:root.label
 Accessible.description:root.description
 Accessible.role:root.kind==='navigate' ? Accessible.Link:Accessible.Grouping
 Accessible.onPressAction:if(root.available && root.kind==='navigate')root.activated()
 Rectangle{anchors{left:parent.left;right:parent.right;bottom:parent.bottom}height:root.groupSeparator ? 1:0;color:Theme.isLight ? '#10000000':'#18ffffff'}
 RowLayout{
  anchors.fill:parent;anchors.leftMargin:0;anchors.rightMargin:0;spacing:14
  SettingsSidebarIcon{
   visible:!!root.routeIcon
   Layout.preferredWidth:22;Layout.preferredHeight:22
   source:visible ? (Quickshell.shellDir + "/qi")+'/assets/icons/settings/'+root.routeIcon : ''
  }
  Image{visible:root.iconIndex>=0;Layout.preferredWidth:22;Layout.preferredHeight:22;source:/* YEMI-Shell: row tiles are ours */ root.iconIndex===1 || root.iconIndex===2 ? (Quickshell.shellDir + "/qi")+'/assets/icons/yemi/settings/'+(root.iconIndex===1 ? 'widgets':'auto-lock')+'.svg' : '';sourceSize:Qt.size(128,128);sourceClipRect:root.iconIndex===0 ? Qt.rect(38,35,56,54):Qt.rect(0,0,128,128);fillMode:Image.PreserveAspectFit;smooth:true;mipmap:true}

  ColumnLayout{
   id:labels;Layout.fillWidth:true;spacing:4
   Text{Layout.fillWidth:true;text:I18n.tr(root.label);color:Theme.textPrimary;font.family:'SF Pro Text';font.pixelSize:13;wrapMode:Text.WordWrap}
   Text{Layout.fillWidth:true;text:I18n.tr(root.description);visible:!!text;color:Theme.textSecondary;font.family:'SF Pro Text';font.pixelSize:12;wrapMode:Text.WordWrap}
  }
  TahoeButton{
   visible:root.secondaryButtonText.length>0
   enabled:root.available
   text:root.secondaryButtonText
   onClicked:root.secondaryActivated()
  }
  Loader{
   Layout.maximumWidth:root.kind==='switch' ? 38:root.width*.48
   Layout.preferredWidth:root.kind==='switch' ? 38:root.kind==='slider' ? 190:root.kind==='choice' ? (item ? Math.min(300,item.implicitWidth):76):['field','shortcut'].includes(root.kind) ? 190:item ? Math.min(300,item.implicitWidth):0
   Layout.preferredHeight:item ? item.implicitHeight:30
   enabled:root.available
   sourceComponent:root.kind==='switch' ? toggle:root.kind==='choice' ? choice:root.kind==='slider' ? slider:root.kind==='apps' ? apps:root.kind==='color' ? color:root.kind==='time' ? time:root.kind==='shortcut' ? shortcut:root.kind==='field' ? field:root.kind==='button' ? button:info
  }
  TahoeButton{visible:root.resetVisible;enabled:root.resetEnabled;text:I18n.tr('Reset');Accessible.name:I18n.tr('Reset')+' '+root.label;onClicked:root.resetRequested()}
 }
 Rectangle{anchors.fill:parent;anchors.leftMargin:-12;anchors.rightMargin:-12;anchors.topMargin:-4;anchors.bottomMargin:-4;radius:7;color:Theme.fillHover;visible:rowMouse.containsMouse && root.kind==='navigate';z:-1}
 MouseArea{id:rowMouse;anchors.fill:parent;anchors.leftMargin:-12;anchors.rightMargin:-12;anchors.topMargin:-4;anchors.bottomMargin:-4;enabled:root.available && root.kind==='navigate';hoverEnabled:true;cursorShape:Qt.PointingHandCursor;onClicked:root.activated()}
 Component{id:info;RowLayout{spacing:9;implicitHeight:Math.max(30,detailValue.implicitHeight)
  Text{id:detailValue;Layout.preferredWidth:Math.max(80,Math.min(260,root.width*.42));wrapMode:Text.Wrap;maximumLineCount:3;text:root.value;color:Theme.textSecondary;font.family:'SF Pro Text';font.pixelSize:12;elide:Text.ElideRight;horizontalAlignment:Text.AlignRight}
  ControlsImpl.IconImage{visible:root.kind==='navigate';source:(Quickshell.shellDir + "/qi")+'/assets/icons/yemi/history-chevron.svg';mirror:true;Layout.preferredWidth:12;Layout.preferredHeight:12;fillMode:Image.PreserveAspectFit;mipmap:true;color:Theme.textSecondary}
 }}
 Component{id:button;TahoeButton{text:I18n.tr(root.buttonText);onClicked:root.activated()}}
 Component{id:time;SettingsTime{value:root.value;onEdited:time=>root.edited(time)}}
 Component{id:shortcut;ShortcutRecorder{value:root.value;onRecorded:chord=>root.edited(chord)}}
 Component{id:apps;SettingsAppPicker{value:root.value;onEdited:value=>root.edited(value)}}
 Component{id:color;ColorSetting{label:root.label;compact:true;value:root.value;onPicked:value=>root.edited(String(value))}}
 Component{id:field;TahoeField{maximumLength:root.maximumLength;text:root.value;selectByMouse:true;onEditingFinished:if(acceptableInput && text!==root.value)root.edited(text);Keys.onEscapePressed:{text=root.value;focus=false}}}
 Component{id:choice;TahoeCombo{model:root.choices;currentIndex:root.selection;displayText:currentIndex<0 ? I18n.tr('Not selected'):currentText;onActivated:index=>root.picked(index)}}
 Component{id:toggle;Switch{
  id:control
  Accessible.name:I18n.tr(root.label)
  hoverEnabled:true
  focusPolicy:Qt.StrongFocus
  implicitWidth:38;implicitHeight:23;padding:0;checked:root.checked
  onToggled:root.toggled(checked)
  indicator:Rectangle{implicitWidth:38;implicitHeight:23;radius:12;border.width:control.visualFocus ? 2:control.hovered ? 1:0;border.color:Theme.textPrimary;opacity:control.down ? .78:1;color:control.checked ? Theme.accent:Theme.isLight ? '#b9bbc2':'#62636a';Rectangle{x:control.checked ? 17:2;y:2;width:19;height:19;radius:10;color:'white';Behavior on x{NumberAnimation{duration:ShellMotion.fade(.35)}}}}
 }}
 Component{id:slider;Item{
  implicitHeight:32
  RowLayout{anchors.fill:parent;spacing:10
   Text{objectName:'settings-slider-value';visible:root.livePercentage || !!root.value;Layout.preferredWidth:visible ? Math.max(44,implicitWidth):0;text:root.livePercentage ? Math.round(control.value*100)+'%':root.value;color:Theme.textSecondary;font.pixelSize:11;horizontalAlignment:Text.AlignRight;elide:Text.ElideRight}
   TahoeSlider{
    id:control;objectName:'settings-slider-control';Layout.fillWidth:true;fillColor:Theme.accent;from:root.minimum;to:root.maximum;stepSize:root.step
    property bool pending:false
    property string gestureIdentity:''
    function finish(pointer){
     if(root.livePercentage && pointer && gestureIdentity!==root.valueIdentity)return
     pending=root.livePercentage && Math.abs(root.number-value)>Math.max(.001,root.step/2)
     root.committed(value)
     if(pending)settle.restart()
    }
    Binding{target:control;property:'value';value:root.number;when:!root.livePercentage || (!control.pressed && !control.pending);restoreMode:Binding.RestoreNone}
    onPressedChanged:{if(pressed){gestureIdentity=root.valueIdentity;pending=root.livePercentage;settle.stop()}else finish(true)}
    onMoved:{
     if(pressed && root.liveVolume && gestureIdentity===root.valueIdentity)root.committed(value)
     if(root.livePercentage && !pressed){pending=true;settle.restart()}
    }
    Keys.onReleased:event=>{if([Qt.Key_Left,Qt.Key_Right,Qt.Key_Home,Qt.Key_End,Qt.Key_Up,Qt.Key_Down,Qt.Key_PageUp,Qt.Key_PageDown].includes(event.key))finish(false)}
    Connections{target:root
     function onNumberChanged(){if(!control.pressed && control.pending && Math.abs(root.number-control.value)<=Math.max(.001,root.step/2)){control.pending=false;settle.stop()}}
     function onValueIdentityChanged(){control.pending=false;settle.stop()}
    }
    Timer{id:settle;interval:1500;onTriggered:control.pending=false}
   }
  }
 }}
}
