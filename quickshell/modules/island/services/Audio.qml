pragma Singleton

import QtQuick
import "../../../services" as QsServices

// Adapter: the shell's audio service (services/Audio.qml, with its volume
// safeguard) under latto's Audio API.
QtObject {
    readonly property real volume: QsServices.Audio.volume || 0
    readonly property bool muted: !!QsServices.Audio.muted
    readonly property bool hasMicrophone: !!(QsServices.Audio.source && QsServices.Audio.source.audio)
    readonly property bool microphoneMuted: hasMicrophone && !!QsServices.Audio.sourceMuted

    function setVolume(value) { QsServices.Audio.setVolume(Math.max(0, Math.min(1, value))); }
    function toggleMute() { QsServices.Audio.toggleMute(); }
    function toggleMicrophone() { if (hasMicrophone) QsServices.Audio.toggleSourceMute(); }
}
