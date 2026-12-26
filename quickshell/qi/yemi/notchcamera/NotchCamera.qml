// YEMI-Shell: the island's Camera mirror, layout A (owner, 2026-12-25), in place of rosa's (page 5,
// ShelfCamera): one lifted card. The camera stays off until "Open camera" (rosa's privacy rule) and goes off
// again on Stop or when the island closes; while it is on a green "Camera on" dot shows. Keys under the
// picture: Mirror (mirrored / true view), Light (a bright ring round the picture to light the face), Snapshot
// (a still saved to Pictures) and Stop. Camera: Qt Multimedia, as rosa. Sums in notchcamera.js.
import QtQuick
import QtQuick.Effects
import QtMultimedia
import Quickshell
import Quickshell.Widgets
import "../islandstyle.js" as ST
import "../notchwidgets" as NW
import "../notchhome/notchhome.js" as NH
import "../../../singletons" as QsSingletons
import "notchcamera.js" as K

Item {
    id: cam
    objectName: "notchCamera"
    property real u: 1
    readonly property var wantSize: K.size(u)
    readonly property color accent: QsSingletons.Theme.vermLit
    property bool requested: false        // the camera is on only after "Open camera"
    property bool mirrored: true
    property bool light: false
    property string saved: ""             // the last snapshot's file name, shown for a few seconds
    property bool allowCamera: true       // tests turn the real camera off
    readonly property bool live: requested && visible && !!QsWindow.window && QsWindow.window.visible
    // rosa's page sits 16 px in; this evens the island's margin to 22 all round, like Home
    transform: Translate { y: NH.FRAME_NUDGE }
    onVisibleChanged: if (!visible) requested = false     // closing the island turns the camera off

    component Key: Item {
        id: key
        property string glyph; property string word; property bool filled: false; property color tint: cam.accent; property real s: 36
        signal pressed()
        width: Math.max(s, 46) * cam.u; height: (s + 16) * cam.u
        NW.RaisedKey { anchors.horizontalCenter: parent.horizontalCenter; size: key.s * cam.u; filled: key.filled; accent: key.tint; glyph: key.glyph; onPressed: key.pressed() }
        Text { y: (key.s + 3) * cam.u; anchors.horizontalCenter: parent.horizontalCenter; text: key.word; color: ST.C.textDim; font.pixelSize: ST.T.xs * cam.u }
    }

    NW.LiftCard {
        id: card
        objectName: "cameraCard"
        u: cam.u; anchors.fill: parent

        // ── closed: the camera is off ────────────────────────────
        Rectangle {
            objectName: "cameraClosed"
            visible: !cam.requested
            anchors.fill: parent; anchors.margins: 12 * cam.u; radius: 14 * cam.u
            color: QsSingletons.IslandTint.well
            Column {
                anchors.centerIn: parent; spacing: 10 * cam.u
                NW.RaisedKey { objectName: "cameraOpen"; anchors.horizontalCenter: parent.horizontalCenter; size: 56 * cam.u; accent: cam.accent
                               glyph: "\u{f0100}"; onPressed: cam.requested = true }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Open camera"; color: ST.C.text; font.pixelSize: ST.T.xl * cam.u; font.weight: Font.DemiBold }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "It stays off until you tap"; color: ST.C.textDim; font.pixelSize: ST.T.sm * cam.u }
            }
        }

        // ── open: the picture and the keys ───────────────────────
        Item {
            objectName: "cameraOpenView"
            visible: cam.requested
            anchors.fill: parent
            // the ring light: a bright frame round the picture
            Rectangle {
                visible: cam.light
                x: 12 * cam.u - K.RING * cam.u / 2; y: 12 * cam.u - K.RING * cam.u / 2
                width: parent.width - 24 * cam.u + K.RING * cam.u; height: K.PICTURE_H * cam.u + K.RING * cam.u
                radius: (14 + K.RING / 2) * cam.u; color: "#fff8e1"
            }
            ClippingRectangle {
                id: frame
                x: 12 * cam.u; y: 12 * cam.u; width: parent.width - 24 * cam.u; height: K.PICTURE_H * cam.u
                radius: 14 * cam.u; color: "#101012"
                Loader {
                    id: camera
                    anchors.fill: parent
                    active: cam.requested && cam.allowCamera
                    sourceComponent: Item {
                        property alias shot: imageCapture
                        readonly property int cameras: devices.videoInputs.length
                        readonly property string problem: K.problemText(cameras, cameraItem.error !== Camera.NoError ? cameraItem.errorString : "")
                        MediaDevices { id: devices }
                        Camera { id: cameraItem; cameraDevice: devices.defaultVideoInput; active: cam.live && devices.videoInputs.length > 0 }
                        ImageCapture { id: imageCapture; onImageSaved: (id, path) => { cam.saved = K.fileName(path); savedTimer.restart() } }
                        CaptureSession { camera: cameraItem; videoOutput: preview; imageCapture: imageCapture }
                        VideoOutput {
                            id: preview
                            anchors.fill: parent
                            fillMode: VideoOutput.PreserveAspectCrop
                            transform: Scale { xScale: cam.mirrored ? -1 : 1; origin.x: preview.width / 2 }
                        }
                        Text { anchors.centerIn: parent; width: parent.width - 32; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
                               visible: parent.problem !== ""; text: parent.problem; color: ST.C.text; font.pixelSize: ST.T.lg * cam.u }
                    }
                }
                Row {   // the camera is live
                    objectName: "cameraLiveDot"
                    x: 10 * cam.u; y: 10 * cam.u; spacing: 5 * cam.u
                    Rectangle { width: 8 * cam.u; height: width; radius: width / 2; color: "#40c057"; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: "Camera on"; color: "#d3f9d8"; style: Text.Raised; styleColor: "#80000000"; font.pixelSize: ST.T.sm * cam.u; font.weight: Font.DemiBold }
                }
                Rectangle {   // "Saved" after a snapshot
                    visible: cam.saved !== ""
                    anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 8 * cam.u
                    height: 24 * cam.u; width: savedText.implicitWidth + 20 * cam.u; radius: height / 2; color: "#cc17181b"
                    Text { id: savedText; anchors.centerIn: parent; text: "Saved to Pictures"; color: ST.C.text; font.pixelSize: ST.T.sm * cam.u }
                }
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 6 * cam.u
                spacing: 8 * cam.u
                Key { objectName: "cameraMirror"; glyph: "\u{f0d36}"; word: cam.mirrored ? "Mirror" : "True view"; filled: cam.mirrored; onPressed: cam.mirrored = !cam.mirrored }
                Key { objectName: "cameraLight"; glyph: "\u{f0335}"; word: "Light"; filled: cam.light; onPressed: cam.light = !cam.light }
                Key { objectName: "cameraSnapshot"; glyph: "\u{f0100}"; word: "Snapshot"; filled: true; tint: "#ffffff"; s: 44
                      onPressed: if (camera.item && camera.item.cameras > 0) camera.item.shot.captureToFile(K.snapshotPath(Quickshell.env("HOME"), new Date())) }
                Key { objectName: "cameraStop"; glyph: "\u{f05df}"; word: "Stop"; filled: true; tint: "#ff6b6b"; onPressed: cam.requested = false }
            }
        }
    }
    Timer { id: savedTimer; interval: 2500; onTriggered: cam.saved = "" }
}
