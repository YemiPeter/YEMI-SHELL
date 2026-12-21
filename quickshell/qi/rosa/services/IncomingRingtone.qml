pragma Singleton
// From Quickintosh (GPL-3.0-or-later), rosa/services/IncomingRingtone.qml @ assembled-from-e73d11fadafc; see qi/NOTICE.
import QtQuick
import QtMultimedia
import Quickshell
import qs.qi.services
import qs.qi.rosa.services
Singleton{
 id:root
 readonly property var preferences:SettingsPreferences.notifications
 readonly property bool ringing:VoiceCalls.enabled && VoiceCalls.showIncoming && preferences.callRingtoneEnabled
 readonly property url source:preferences.callRingtone==='custom' ? preferences.callRingtoneFile:'file:///usr/share/sounds/freedesktop/stereo/phone-incoming-call.oga' /* YEMI-Shell: freedesktop ringtone; rosa's are Apple's */
 onRingingChanged:{if(ringing && preferences.callRingtoneVolume>0 && /^(file:|\/)/.test(String(source)))player.play();else player.stop()}
 onSourceChanged:player.stop()
 AudioOutput{id:audio;volume:Math.max(0,Math.min(1,root.preferences.callRingtoneVolume))}
 MediaPlayer{id:player;source:root.source;audioOutput:audio;loops:MediaPlayer.Infinite;onErrorOccurred:(error,message)=>console.warn('Call ringtone:',message)}
 function silence(){player.stop()}
}
