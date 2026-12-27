pragma Singleton
// From Quickintosh (GPL-3.0-or-later), services/PrivacyPresentation.qml @ assembled-from-e73d11fadafc; see qi/NOTICE.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.qi.services
import "../yemi/fullscreenfocus.js" as Focus
Singleton {
 id:root
 property var focused:({})
 property int epoch:0
 property bool again:false
 property bool initialized:false
 function refresh(){if(query.running){again=true;return}query.running=true}
 function fullscreen(name){
  const mon=Hyprland.monitors.values.find(m=>m.name===name)
  const active=Hyprland.activeToplevel
  const foreign=ToplevelManager.activeToplevel
  // The focused foreign handle is immediate. Match its workspace so a stale
  // handle during a switch can never hide the island on the next workspace.
  if(active && foreign && active.wayland===foreign && active.monitor?.name===name &&
     active.workspace?.id===mon?.activeWorkspace?.id)return foreign.fullscreen
  return !!root.focused[name]
 }
 function setCorner(screenName,show){}
 CompositorQuery {
  id:query
  queries:['activewindow','monitors']
  command:[(Quickshell.env("QUICKINTOSH_ISOLATED")==="1" ? "$out/.missing/quickintoshQuery/bin/quickintosh-query" : "hyprctl"),'-j','--batch','activewindow;monitors']
  onFinished:text=>{ // YEMI-Shell: read by fullscreenfocus.js
   const next=Focus.focused(text)
   if(!next)return // no answer: keep the last known state
   if(JSON.stringify(next)!==JSON.stringify(root.focused))root.focused=next
   root.initialized=true;root.epoch++
  }
  onExited:if(root.again){root.again=false;Qt.callLater(root.refresh)}
 }
 Connections{target:Hyprland
  function onRawEvent(event){
   if(['fullscreen','activewindowv2','workspace','workspacev2','focusedmon','activespecial','activespecialv2','openwindow','closewindow'].includes(event.name))root.refresh()
  }
  function onActiveToplevelChanged(){root.refresh()}
 }
 Connections{target:SettingsPreferences;function onLockedChanged(){root.refresh()}}
 Timer{interval:10000;running:true;repeat:true;triggeredOnStart:true;onTriggered:root.refresh()} // YEMI-Shell: slower safety poll (was 1 s; events do the work)
}
