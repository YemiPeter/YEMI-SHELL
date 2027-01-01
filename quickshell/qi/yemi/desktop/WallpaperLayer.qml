// The Mac style's Niri wallpaper layer, one window per screen, just above skwd's. Loaded only on
// Niri (on Hyprland skwd paints alone; Niri keeps this beside Backdrop for the wallpaper overview).
// It was inside the old launcher (attic/old-launcher, SpotlightWindow.qml, from Quickintosh,
// GPL-3.0-or-later); the launcher went, this stays.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.qi.startup as Startup
import qs.qi.components.glass
import qs.qi.services

Variants {
    model: Quickshell.screens
    PanelWindow {
        Binding on visible { when: Startup.Gate.pending; value: false }

        id: bgWin
        WallpaperEngine { id: enginePlayer; output: bgWin.modelData.name }
        readonly property bool liveBackground: enginePlayer.showing && !GlassWallpaper.preview
        mask: Region {}
        required property var modelData
        screen: modelData
        WlrLayershell.layer:     WlrLayer.Background
        WlrLayershell.namespace: "quickshell:wallpaper"
        exclusiveZone: -1
        anchors { top: true; left: true; right: true; bottom: true }
        color: liveBackground ? "transparent" : ShellConfig.options.wallpaper.backgroundColor

        property string source: ""
        readonly property string candidate: GlassWallpaper.preview || WallpaperSettings.pathFor(screen.name) ||
            (GlassWallpaper.videoActive ? "" : GlassWallpaper.originalPath)
        Binding {
            target: bgWin
            property: "source"
            value: bgWin.candidate
            when: !enginePlayer.waiting || !!GlassWallpaper.preview
            restoreMode: Binding.RestoreNone
        }
        property var currentImg: null

        onSourceChanged: {
            if (source === "") {
                currentImg = null
                for (var i = bgContent.children.length - 1; i >= 0; i--) bgContent.children[i].destroy()
                return
            }
            currentImg = imgComp.createObject(bgContent, { path: source })
            if (currentImg.status === Image.Ready) GlassWallpaper.settle(currentImg.path)
        }

        Component.onCompleted: {
            if (source !== "") {
                currentImg = imgComp.createObject(bgContent, { path: source })
                if (currentImg.status === Image.Ready) GlassWallpaper.settle(currentImg.path)
            }
        }

        Item {
            id: bgContent
            opacity: bgWin.liveBackground ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: ShellConfig.options.wallpaper.transitionMs } }
            anchors.fill: parent
        }

        Rectangle{anchors.fill:parent;color:"black";opacity:ShellConfig.options.wallpaper.dim;z:2}
        Column {
            anchors.centerIn: parent
            spacing: 8
            visible: !bgWin.liveBackground && ShellConfig.ready && I18n.ready && bgWin.source === "" && !GlassWallpaper.videoActive

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: I18n.tr("Aucun fond d'écran")
                color: "#ffffff"
                opacity: 0.9
                font.pixelSize: 24
                font.weight: Font.Medium
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: I18n.tr("Choisis une image dans Réglages › Fond d'écran, ou ajoute-en dans") + " " + ShellConfig.options.spotlight.indexing.wallpaperDir
                color: "#ffffff"
                opacity: 0.55
                font.pixelSize: 14
            }
        }

        Component {
            id: imgComp
            Image {
                id: img
                property string path
                anchors.fill: parent
                source: path !== "" ? "file://" + path : ""
                fillMode: ShellConfig.options.wallpaper.fit==='fit' ? Image.PreserveAspectFit:ShellConfig.options.wallpaper.fit==='stretch' ? Image.Stretch:ShellConfig.options.wallpaper.fit==='center' ? Image.Pad:Image.PreserveAspectCrop
                asynchronous: true

                cache: true
                sourceSize: Qt.size(bgWin.width * (bgWin.screen?.devicePixelRatio ?? 1),
                                     bgWin.height * (bgWin.screen?.devicePixelRatio ?? 1))
                opacity: 0

                onStatusChanged: if (status === Image.Ready) { fadeAnim.start(); if (bgWin.currentImg === img) GlassWallpaper.settle(path) }

                NumberAnimation on opacity {
                    id: fadeAnim
                    running: false
                    from: 0
                    to: 1
                    duration: ShellConfig.options.wallpaper.transitionMs
                }

                Timer {
                    running: bgWin.currentImg !== img && bgWin.currentImg !== null && bgWin.currentImg.status === Image.Ready
                    interval: ShellConfig.options.wallpaper.transitionMs+10
                    onTriggered: img.destroy()
                }
            }
        }
    }
}
