pragma Singleton
// From Quickintosh (GPL-3.0-or-later), rosa/services/Recorder.qml @ assembled; see qi/NOTICE.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.qi.rosa.services
Singleton {
 id:root
 property int pid:0
 property bool active:false
 property double startedAt:0
 property int elapsed:0
 // YEMI-Shell: pause: a paused recording has no program running, only this file; its time goes on from there
 property bool paused:false
 property int before:0
 function hold(){if(root.active)Quickshell.execDetached([Quickshell.shellDir+"/scripts/screen-record.sh",root.paused ? "resume":"pause"])}
 FileView {
  path:(Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME")+"/.local/state")+"/nixos-rice/wf-recorder.paused"
  watchChanges:true; printErrors:false
  onFileChanged:reload()
  onLoaded:{root.before=root.elapsed;root.paused=true;root.active=true}
  onLoadFailed:{if(!root.paused)return;root.paused=false;if(root.pid<=0){root.active=false;root.before=0}}
 }
 property string file:""
 readonly property string monitor:Focus.screen ? Focus.screen.name : ""
 readonly property string clock:Math.floor(root.elapsed/60)+":"+String(root.elapsed%60).padStart(2,"0")
 FileView {
  path:(Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME")+"/.local/state")+"/nixos-rice/wf-recorder.pid"
  watchChanges:true; printErrors:false
  onFileChanged:reload()
  onLoaded:{root.pid=parseInt(text().trim())||0;if(root.pid>0){root.startedAt=Date.now()/1000-root.before;check.running=true}}
  onLoadFailed:{root.pid=0;if(!root.paused){root.active=false;root.before=0}}
 }
 Process {id:check;command:["kill","-0",String(root.pid)];onExited:code=>{if(code===0)root.active=true;else{root.pid=0;if(!root.paused){root.active=false;root.before=0}}}}
 Timer {interval:1000;repeat:true;running:root.pid>0;onTriggered:{if(!check.running)check.running=true;root.elapsed=Math.max(0,Math.floor(Date.now()/1000-root.startedAt))}}
 // YEMI-Shell: record stop hit (the resting face says whether a press is on its Stop key)
 function stop(){if(root.active)Quickshell.execDetached([Quickshell.shellDir+"/scripts/screen-record.sh","stop"])} // YEMI-Shell: island recorder
}
