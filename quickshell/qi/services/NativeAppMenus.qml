pragma Singleton
// From Quickintosh (GPL-3.0-or-later), services/NativeAppMenus.qml @ assembled; see qi/NOTICE.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.qi.ui.topbar.menubar.globalmenu
Singleton {
 id:root
 property var menus:[]
 property int actionSerial:0
 readonly property int focusedPid:GlobalMenuService.desktopMode ? 0:Number(GlobalMenuService.windowSnapshot?.pid || 0)
 function send(data){if(worker.running)worker.write(JSON.stringify(data)+'\n')}
 onFocusedPidChanged:{menus=[];send({focus:focusedPid})}
 function invoke(owner,id,targetPid){send({action:'invoke',owner:owner,id:id,targetPid:targetPid || root.focusedPid,token:++root.actionSerial})}
 function open(owner,id){send({action:'open',owner:owner,id:id})}
 Process{id:worker;running:true;stdinEnabled:true;command:['/usr/bin/python3',Quickshell.shellPath('qi/services/appmenu-broker.py')]
  onStarted:root.send({focus:root.focusedPid})
  stdout:SplitParser{onRead:line=>{try{const result=JSON.parse(line);if(result.actionResult!==undefined){if(!result.ok)MenuActions.report(result.error || 'Action failed')}else if(result.pid===root.focusedPid)root.menus=result.menus}catch(error){console.warn('App menu response:',error)}}}
 }
}
