pragma Singleton
// From Quickintosh (GPL-3.0-or-later), services/NotificationAudio.qml @ assembled-from-e73d11fadafc; see qi/NOTICE.
import QtQuick
import QtMultimedia
import Quickshell
import Quickshell.Io
import qs.qi.services
import "../notification-sounds/policy.js" as Policy
Singleton {
 id:root
 readonly property var preferences:SettingsPreferences.notifications
 readonly property bool dnd:ShellConfig.options.session.focus
 // YEMI-Shell: freedesktop tones (sound-theme-freedesktop). Their Rebound, Glass and Ping are
 // Apple's sounds, not ours to publish; the keys stay so saved choices keep working.
 readonly property var names:['Message','Bell','Complete','Custom File']
 readonly property var files:({rebound:'message.oga',glass:'bell.oga',ping:'complete.oga'})
 readonly property var keys:['rebound','glass','ping','custom']
 property double lastAt:0
 property string lastEvent:''
 property string pending:''
 property int played:0
 readonly property url selectedSource:preferences.sound==='custom' ? preferences.soundFile:'file:///usr/share/sounds/freedesktop/stereo/'+(files[preferences.sound] || files.rebound)
 onSelectedSourceChanged:stop()
 function stop(){pending='';effect.stop();player.stop()}
 onDndChanged:if(dnd)stop()
 Connections{target:SettingsPreferences.notifications;function onSoundsChanged(){if(!root.preferences.sounds)root.stop()}}
 function play(preview,notification,rule){
  const hints=notification?.hints || {}
  if(!Policy.permitted({dnd:root.dnd,ready:ShellConfig.ready===true && SettingsPreferences.ready===true,replayed:!!notification?.lastGeneration,preview:preview,enabled:root.preferences.sounds,
      allowed:ShellConfig.options.notifications.enable && rule?.allowed!==false,
      appSound:rule?.sounds!==false,suppress:!preview && (hints['suppress-sound']===true || hints['suppress-sound']===1),
      volume:root.preferences.soundVolume}))return false
  const stamp=notification ? String(notification.id)+':'+notification.summary+':'+notification.body:''
  if(!preview && (Date.now()-lastAt<700 || stamp===lastEvent))return false
  if(!String(selectedSource))return false
  if(preferences.sound==='custom' && !/^(file:|\/)/.test(String(selectedSource)))return false
  stop()
  if(!preview){lastAt=Date.now();lastEvent=stamp}
  pending=String(selectedSource)
  if(true){ // YEMI-Shell: freedesktop .oga tones play through MediaPlayer
   player.source=selectedSource
   if(player.mediaStatus===MediaPlayer.LoadedMedia || player.mediaStatus===MediaPlayer.BufferedMedia)startCustom()
   else player.play()
  }else if(effect.status===SoundEffect.Ready){effect.play();played++;pending=''}
  return true
 }
 function startCustom(){if(!pending || dnd)return;player.play();played++;pending=''}
 SoundEffect{
  id:effect;source:'' /* YEMI-Shell: unused, MediaPlayer plays every tone */
  volume:Math.max(0,Math.min(1,root.preferences.soundVolume))
  onStatusChanged:if(status===SoundEffect.Error){root.pending='';console.warn('Notification sound could not be loaded')}else if(status===SoundEffect.Ready && root.pending && !root.dnd){play();root.played++;root.pending=''}
 }
 AudioOutput{id:output;volume:Math.max(0,Math.min(1,root.preferences.soundVolume))}
 MediaPlayer{
  id:player;audioOutput:output
  onMediaStatusChanged:if(mediaStatus===MediaPlayer.LoadedMedia || mediaStatus===MediaPlayer.BufferedMedia)root.startCustom()
  onErrorOccurred:(error,message)=>{root.pending='';console.warn('Notification sound:',message)}
 }
 IpcHandler{
  target:'notificationAudio'
  function state():string{return JSON.stringify({enabled:root.preferences.sounds,dnd:root.dnd,sound:root.preferences.sound,volume:root.preferences.soundVolume,played:root.played})}
  function preview():bool{return root.play(true,null,null)}
 }
}
