pragma Singleton

import QtQuick
import "../../../services" as QsServices

// Adapter: the shell's privacy service under latto's Privacy API.
// camera stays false until the shell has a camera-in-use source.
QtObject {
    readonly property bool microphone: !!QsServices.Privacy.micActive
    readonly property bool camera: false
    readonly property bool recording: !!QsServices.Privacy.screenSharing
    readonly property bool active: Settings.privacyIndicators && (microphone || camera || recording)
}
